; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; BF16 router, 16 x 48 tile, cluster of four, 257..384 rows.
; LDS 308240 B, kernarg 96 B, code 54972 B.
bits 64

    db 0x10, 0xb4, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x60, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x15, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbf850001    ; 00024: s_clause 0x1
    dd 0xf4103900, 0xf8000040    ; 00028: s_load_b64 s[100:101], s[0:1], 0x40 nv
    dd 0xf4105800, 0xf8000048    ; 00030: s_load_b128 s[96:99], s[0:1], 0x48 nv
    dd 0xbf88ff83    ; 00038: s_wait_alu depctr_vm_vsrc(0)
    dd 0xb883199c    ; 0003c: s_getreg_b32 s3, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0xbfc70000    ; 00040: s_wait_kmcnt 0x0
    dd 0x8102ff60, 0xfffffbff    ; 00044: s_add_co_i32 s2, s96, 0xfffffbff
    dd 0xbf870009    ; 0004c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0aff02, 0xfffffc00    ; 00050: s_cmp_lt_u32 s2, 0xfffffc00
    dd 0xbfa20089    ; 00058: s_cbranch_scc1 137
    dd 0xf4103980, 0xf8000058    ; 0005c: s_load_b64 s[102:103], s[0:1], 0x58 nv
    dd 0x8182a061    ; 00064: s_sub_co_i32 s2, s97, 32
    dd 0xbf8704c9    ; 00068: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf08ff02, 0x00000160    ; 0006c: s_cmp_gt_u32 s2, 0x160
    dd 0x980280c1    ; 00074: s_cselect_b32 s2, -1, 0
    dd 0x8b049f61    ; 00078: s_and_b32 s4, s97, 31
    dd 0x980480c1    ; 0007c: s_cselect_b32 s4, -1, 0
    dd 0x8c020402    ; 00080: s_or_b32 s2, s2, s4
    dd 0xbf870009    ; 00084: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 00088: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa4007c    ; 0008c: s_cbranch_vccnz 124
    dd 0x8102c762    ; 00090: s_add_co_i32 s2, s98, -7
    dd 0xbf8704c9    ; 00094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac602    ; 00098: s_cmp_lt_u32 s2, -6
    dd 0x980280c1    ; 0009c: s_cselect_b32 s2, -1, 0
    dd 0xbf048163    ; 000a0: s_cmp_lt_i32 s99, 1
    dd 0x980480c1    ; 000a4: s_cselect_b32 s4, -1, 0
    dd 0x8c020402    ; 000a8: s_or_b32 s2, s2, s4
    dd 0xbf870009    ; 000ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e02    ; 000b0: s_and_b32 s2, s2, exec_lo
    dd 0xbfa20072    ; 000b4: s_cbranch_scc1 114
    dd 0x8102a061    ; 000b8: s_add_co_i32 s2, s97, 32
    dd 0x81048f60    ; 000bc: s_add_co_i32 s4, s96, 15
    dd 0xb885199c    ; 000c0: s_getreg_b32 s5, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0xbead0080    ; 000c4: s_mov_b32 s45, 0
    dd 0x8b02ff02, 0x0000ffff    ; 000c8: s_and_b32 s2, s2, 0xffff
    dd 0x85218404    ; 000d0: s_lshr_b32 s33, s4, 4
    dd 0x9602ff02, 0x0000aaab    ; 000d4: s_mul_i32 s2, s2, 0xaaab
    dd 0xbf8704d9    ; 000dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x856b9502    ; 000e0: s_lshr_b32 vcc_hi, s2, 21
    dd 0xbf078005    ; 000e4: s_cmp_lg_u32 s5, 0
    dd 0x96026b21    ; 000e8: s_mul_i32 s2, s33, vcc_hi
    dd 0x980580c1    ; 000ec: s_cselect_b32 s5, -1, 0
    dd 0x9304ff72, 0x0004000c    ; 000f0: s_bfe_u32 s4, ttmp6, 0x4000c
    dd 0xbf068304    ; 000f8: s_cmp_eq_u32 s4, 3
    dd 0x980680c1    ; 000fc: s_cselect_b32 s6, -1, 0
    dd 0xbf06ff61, 0x00000180    ; 00100: s_cmp_eq_u32 s97, 0x180
    dd 0x982c80c1    ; 00108: s_cselect_b32 s44, -1, 0
    dd 0xbf8704c9    ; 0010c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0x8b062c06    ; 00110: s_and_b32 s6, s6, s44
    dd 0xbf07ff61, 0x00000180    ; 00114: s_cmp_lg_u32 s97, 0x180
    dd 0x982b80c1    ; 0011c: s_cselect_b32 s43, -1, 0
    dd 0x8b050506    ; 00120: s_and_b32 s5, s6, s5
    dd 0x8b057e05    ; 00124: s_and_b32 s5, s5, exec_lo
    dd 0xbfa10012    ; 00128: s_cbranch_scc0 18
    dd 0xbf0aff60, 0x00000201    ; 0012c: s_cmp_lt_u32 s96, 0x201
    dd 0x980580c1    ; 00134: s_cselect_b32 s5, -1, 0
    dd 0xbf0aff02, 0x00000101    ; 00138: s_cmp_lt_u32 s2, 0x101
    dd 0x980680c1    ; 00140: s_cselect_b32 s6, -1, 0
    dd 0xbf870009    ; 00144: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b050605    ; 00148: s_and_b32 s5, s5, s6
    dd 0xbf068662    ; 0014c: s_cmp_eq_u32 s98, 6
    dd 0x980680c1    ; 00150: s_cselect_b32 s6, -1, 0
    dd 0x8107ff60, 0xffffff9f    ; 00154: s_add_co_i32 s7, s96, 0xffffff9f
    dd 0x8b050506    ; 0015c: s_and_b32 s5, s6, s5
    dd 0xbf0aff07, 0x00000120    ; 00160: s_cmp_lt_u32 s7, 0x120
    dd 0x980680c1    ; 00168: s_cselect_b32 s6, -1, 0
    dd 0xbf870009    ; 0016c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b2d0605    ; 00170: s_and_b32 s45, s5, s6
    dd 0xbf870009    ; 00174: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b057e2d    ; 00178: s_and_b32 s5, s45, exec_lo
    dd 0xbe850002    ; 0017c: s_mov_b32 s5, s2
    dd 0xbfa10005    ; 00180: s_cbranch_scc0 5
    dd 0x81058321    ; 00184: s_add_co_i32 s5, s33, 3
    dd 0xbf870499    ; 00188: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b05ff05, 0x000001fc    ; 0018c: s_and_b32 s5, s5, 0x1fc
    dd 0x96056b05    ; 00194: s_mul_i32 s5, s5, vcc_hi
    dd 0x8b068f72    ; 00198: s_and_b32 s6, ttmp6, 15
    dd 0x81048104    ; 0019c: s_add_co_i32 s4, s4, 1
    dd 0xbf870499    ; 001a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96040475    ; 001a4: s_mul_i32 s4, ttmp9, s4
    dd 0x81060406    ; 001a8: s_add_co_i32 s6, s6, s4
    dd 0xbf068003    ; 001ac: s_cmp_eq_u32 s3, 0
    dd 0x98030675    ; 001b0: s_cselect_b32 s3, ttmp9, s6
    dd 0xbf870009    ; 001b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf030503    ; 001b8: s_cmp_ge_i32 s3, s5
    dd 0xbfa23220    ; 001bc: s_cbranch_scc1 12832
    dd 0x8b047e2d    ; 001c0: s_and_b32 s4, s45, exec_lo
    dd 0xbfa10045    ; 001c4: s_cbranch_scc0 69
    dd 0x86049f03    ; 001c8: s_ashr_i32 s4, s3, 31
    dd 0xbf870499    ; 001cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85049e04    ; 001d0: s_lshr_b32 s4, s4, 30
    dd 0x81040403    ; 001d4: s_add_co_i32 s4, s3, s4
    dd 0xbf870499    ; 001d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x86048204    ; 001dc: s_ashr_i32 s4, s4, 2
    dd 0x85059d04    ; 001e0: s_lshr_b32 s5, s4, 29
    dd 0xbf870499    ; 001e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81050504    ; 001e8: s_add_co_i32 s5, s4, s5
    dd 0x8b05c805    ; 001ec: s_and_b32 s5, s5, -8
    dd 0xbf870009    ; 001f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81e80504    ; 001f4: s_sub_co_i32 s104, s4, s5
    dd 0x8b047e2d    ; 001f8: s_and_b32 s4, s45, exec_lo
    dd 0xbfa20057    ; 001fc: s_cbranch_scc1 87
    dd 0x86049f03    ; 00200: s_ashr_i32 s4, s3, 31
    dd 0xbe831503    ; 00204: s_abs_i32 s3, s3
    dd 0xbe85656b    ; 00208: s_cvt_f32_u32 s5, vcc_hi
    dd 0x81866b80    ; 0020c: s_sub_co_i32 s6, 0, vcc_hi
    dd 0xbf87029a    ; 00210: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840005, 0x02010005    ; 00214: v_s_rcp_f32 s5, s5
    dd 0xa205ff05, 0x4f7ffffe    ; 0021c: s_mul_f32 s5, s5, 0x4f7ffffe
    dd 0xbf87059b    ; 00224: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe856705    ; 00228: s_cvt_u32_f32 s5, s5
    dd 0x96060506    ; 0022c: s_mul_i32 s6, s6, s5
    dd 0xbf870499    ; 00230: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96860605    ; 00234: s_mul_hi_u32 s6, s5, s6
    dd 0x81050605    ; 00238: s_add_co_i32 s5, s5, s6
    dd 0xbf870499    ; 0023c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96850503    ; 00240: s_mul_hi_u32 s5, s3, s5
    dd 0x96066b05    ; 00244: s_mul_i32 s6, s5, vcc_hi
    dd 0x81078105    ; 00248: s_add_co_i32 s7, s5, 1
    dd 0x81830603    ; 0024c: s_sub_co_i32 s3, s3, s6
    dd 0xbf870009    ; 00250: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81866b03    ; 00254: s_sub_co_i32 s6, s3, vcc_hi
    dd 0xbf096b03    ; 00258: s_cmp_ge_u32 s3, vcc_hi
    dd 0x98050507    ; 0025c: s_cselect_b32 s5, s7, s5
    dd 0x98030306    ; 00260: s_cselect_b32 s3, s6, s3
    dd 0x81068105    ; 00264: s_add_co_i32 s6, s5, 1
    dd 0xbf096b03    ; 00268: s_cmp_ge_u32 s3, vcc_hi
    dd 0x98030506    ; 0026c: s_cselect_b32 s3, s6, s5
    dd 0xbf870499    ; 00270: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d030403    ; 00274: s_xor_b32 s3, s3, s4
    dd 0x81b80403    ; 00278: s_sub_co_i32 s56, s3, s4
    dd 0xbfa00042    ; 0027c: s_branch 66
    dd 0x8b008f72    ; 00280: s_and_b32 s0, ttmp6, 15
    dd 0x9301ff72, 0x0004000c    ; 00284: s_bfe_u32 s1, ttmp6, 0x4000c
    dd 0xbf870499    ; 0028c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81018101    ; 00290: s_add_co_i32 s1, s1, 1
    dd 0x96010175    ; 00294: s_mul_i32 s1, ttmp9, s1
    dd 0xbf8704b9    ; 00298: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81000100    ; 0029c: s_add_co_i32 s0, s0, s1
    dd 0xbf068003    ; 002a0: s_cmp_eq_u32 s3, 0
    dd 0x98000075    ; 002a4: s_cselect_b32 s0, ttmp9, s0
    dd 0x38000000    ; 002a8: v_or_b32_e32 v0, s0, v0
    dd 0xbe80007e    ; 002ac: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 002b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940080    ; 002b4: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa531e1    ; 002b8: s_cbranch_execz 12769
    dd 0xca100080, 0x000000c1    ; 002bc: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 002c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068064, 0x00800000, 0x00000000    ; 002c8: global_store_b32 v0, v1, s[100:101]
    dd 0xbfb60003    ; 002d4: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 002d8: s_endpgm
    dd 0x86049f03    ; 002dc: s_ashr_i32 s4, s3, 31
    dd 0xbe851503    ; 002e0: s_abs_i32 s5, s3
    dd 0xbe86656b    ; 002e4: s_cvt_f32_u32 s6, vcc_hi
    dd 0x81876b80    ; 002e8: s_sub_co_i32 s7, 0, vcc_hi
    dd 0xbf87029a    ; 002ec: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840006, 0x02010006    ; 002f0: v_s_rcp_f32 s6, s6
    dd 0xa206ff06, 0x4f7ffffe    ; 002f8: s_mul_f32 s6, s6, 0x4f7ffffe
    dd 0xbf87059b    ; 00300: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe866706    ; 00304: s_cvt_u32_f32 s6, s6
    dd 0x96070607    ; 00308: s_mul_i32 s7, s7, s6
    dd 0xbf870499    ; 0030c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870706    ; 00310: s_mul_hi_u32 s7, s6, s7
    dd 0x81060706    ; 00314: s_add_co_i32 s6, s6, s7
    dd 0xbf870499    ; 00318: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96860605    ; 0031c: s_mul_hi_u32 s6, s5, s6
    dd 0x96066b06    ; 00320: s_mul_i32 s6, s6, vcc_hi
    dd 0xbf870499    ; 00324: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81850605    ; 00328: s_sub_co_i32 s5, s5, s6
    dd 0x81866b05    ; 0032c: s_sub_co_i32 s6, s5, vcc_hi
    dd 0xbf096b05    ; 00330: s_cmp_ge_u32 s5, vcc_hi
    dd 0x98050506    ; 00334: s_cselect_b32 s5, s6, s5
    dd 0xbf8704b9    ; 00338: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81866b05    ; 0033c: s_sub_co_i32 s6, s5, vcc_hi
    dd 0xbf096b05    ; 00340: s_cmp_ge_u32 s5, vcc_hi
    dd 0x98050506    ; 00344: s_cselect_b32 s5, s6, s5
    dd 0x8d050405    ; 00348: s_xor_b32 s5, s5, s4
    dd 0xbf870009    ; 0034c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81e80405    ; 00350: s_sub_co_i32 s104, s5, s4
    dd 0x8b047e2d    ; 00354: s_and_b32 s4, s45, exec_lo
    dd 0xbfa1ffa9    ; 00358: s_cbranch_scc0 65449
    dd 0x86049f03    ; 0035c: s_ashr_i32 s4, s3, 31
    dd 0xbf870009    ; 00360: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x85059b04    ; 00364: s_lshr_b32 s5, s4, 27
    dd 0x85049e04    ; 00368: s_lshr_b32 s4, s4, 30
    dd 0x81050503    ; 0036c: s_add_co_i32 s5, s3, s5
    dd 0x81040403    ; 00370: s_add_co_i32 s4, s3, s4
    dd 0x86058505    ; 00374: s_ashr_i32 s5, s5, 5
    dd 0x8b04c404    ; 00378: s_and_b32 s4, s4, -4
    dd 0xbf870499    ; 0037c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81830403    ; 00380: s_sub_co_i32 s3, s3, s4
    dd 0x87b80305    ; 00384: s_lshl2_add_u32 s56, s5, s3
    dd 0xbf0aff60, 0x00000201    ; 00388: s_cmp_lt_u32 s96, 0x201
    dd 0xbeae0080    ; 00390: s_mov_b32 s46, 0
    dd 0x980380c1    ; 00394: s_cselect_b32 s3, -1, 0
    dd 0xbf0aff02, 0x00000101    ; 00398: s_cmp_lt_u32 s2, 0x101
    dd 0x980280c1    ; 003a0: s_cselect_b32 s2, -1, 0
    dd 0xbf870009    ; 003a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b2a0203    ; 003a8: s_and_b32 s42, s3, s2
    dd 0x8b027e2c    ; 003ac: s_and_b32 s2, s44, exec_lo
    dd 0xbfa1000a    ; 003b0: s_cbranch_scc0 10
    dd 0xbf068662    ; 003b4: s_cmp_eq_u32 s98, 6
    dd 0x980280c1    ; 003b8: s_cselect_b32 s2, -1, 0
    dd 0x8103ff60, 0xffffff9f    ; 003bc: s_add_co_i32 s3, s96, 0xffffff9f
    dd 0x8b022a02    ; 003c4: s_and_b32 s2, s2, s42
    dd 0xbf0aff03, 0x00000120    ; 003c8: s_cmp_lt_u32 s3, 0x120
    dd 0x980380c1    ; 003d0: s_cselect_b32 s3, -1, 0
    dd 0xbf870009    ; 003d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b2e0302    ; 003d8: s_and_b32 s46, s2, s3
    dd 0xf4109400, 0xf8000000    ; 003dc: s_load_b512 s[80:95], s[0:1], 0x0 nv
    dd 0x7e043a80    ; 003e4: v_mov_b64_e32 v[2:3], 0
    dd 0x9618b068    ; 003e8: s_mul_i32 s24, s104, 48
    dd 0x3664008f    ; 003ec: v_and_b32_e32 v50, 15, v0
    dd 0xbfc50000    ; 003f0: s_wait_xcnt 0x0
    dd 0x8b007e2e    ; 003f4: s_and_b32 s0, s46, exec_lo
    dd 0xbfa10004    ; 003f8: s_cbranch_scc0 4
    dd 0xbf870091    ; 003fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b0002, 0x00610732    ; 00400: v_mad_u32_u24 v2, v50, 3, s24
    dd 0x3406049f    ; 00408: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbe9c01eb    ; 0040c: s_mov_b64 s[28:29], src_shared_base
    dd 0xbfc70000    ; 00410: s_wait_kmcnt 0x0
    dd 0xbf870001    ; 00414: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x01510502    ; 00418: v_lshl_add_u64 v[2:3], v[2:3], 2, s[84:85]
    dd 0x8102c121    ; 00420: s_add_co_i32 s2, s33, -1
    dd 0xbe870080    ; 00424: s_mov_b32 s7, 0
    dd 0xbe840090    ; 00428: s_mov_b32 s4, 16
    dd 0xbe900081    ; 0042c: s_mov_b32 s16, 1
    dd 0xbf880f9f    ; 00430: s_wait_alu depctr_va_vdst(0)
    dd 0xee05807c, 0x0000001a, 0x00000002    ; 00434: global_load_b96 v[26:28], v[2:3], off
    dd 0xb0052800    ; 00440: s_movk_i32 s5, 0x2800
    dd 0xbe8100ff, 0x01000000    ; 00444: s_mov_b32 s1, 0x1000000
    dd 0xbe8000ff, 0x07500000    ; 0044c: s_mov_b32 s0, 0x7500000
    dd 0x89020238    ; 00454: s_min_i32 s2, s56, s2
    dd 0xbe9b0007    ; 00458: s_mov_b32 s27, s7
    dd 0x84028402    ; 0045c: s_lshl_b32 s2, s2, 4
    dd 0xbf870009    ; 00460: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x86039f02    ; 00464: s_ashr_i32 s3, s2, 31
    dd 0x81860260    ; 00468: s_sub_co_i32 s6, s96, s2
    dd 0xaa8aff02, 0x00002800    ; 0046c: s_mul_u64 s[10:11], s[2:3], 0x2800
    dd 0x89029006    ; 00474: s_min_i32 s2, s6, 16
    dd 0xbe830001    ; 00478: s_mov_b32 s3, s1
    dd 0x84029002    ; 0047c: s_lshl_b32 s2, s2, 16
    dd 0xbe880000    ; 00480: s_mov_b32 s8, s0
    dd 0xa98c0a50    ; 00484: s_add_nc_u64 s[12:13], s[80:81], s[10:11]
    dd 0x7e0c0500    ; 00488: v_readfirstlane_b32 s6, v0
    dd 0x851a8506    ; 0048c: s_lshr_b32 s26, s6, 5
    dd 0xbf8704b9    ; 00490: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x962fff1a, 0x00002200    ; 00494: s_mul_i32 s47, s26, 0x2200
    dd 0xaa8aff1a, 0x00000280    ; 0049c: s_mul_u64 s[10:11], s[26:27], 0x280
    dd 0x811cff2f, 0x00007400    ; 004a4: s_add_co_i32 s28, s47, 0x7400
    dd 0xbe91001c    ; 004ac: s_mov_b32 s17, s28
    dd 0x8406810a    ; 004b0: s_lshl_b32 s6, s10, 1
    dd 0xbf870009    ; 004b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa99e060c    ; 004b8: s_add_nc_u64 s[30:31], s[12:13], s[6:7]
    dd 0xbe8600ff, 0x00010000    ; 004bc: s_mov_b32 s6, 0x10000
    dd 0x8b09ff1f, 0x01ffffff    ; 004c4: s_and_b32 s9, s31, 0x1ffffff
    dd 0xbe92001e    ; 004cc: s_mov_b32 s18, s30
    dd 0x8c13ff09, 0x80000000    ; 004d0: s_or_b32 s19, s9, 0x80000000
    dd 0x8b097e2d    ; 004d8: s_and_b32 s9, s45, exec_lo
    dd 0xd0710001, 0x7c000000, 0x7c7c0010    ; 004dc: tensor_load_to_lds s[16:19], s[0:7]
    dd 0x7e000000    ; 004e8: v_nop
    dd 0xbfa10008    ; 004ec: s_cbranch_scc0 8
    dd 0xbf068080    ; 004f0: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 004f4: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 004f8: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 004fc: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00500: s_barrier_signal -3
    dd 0xbf94fffd    ; 00504: s_barrier_wait 0xfffd
    dd 0xbe8800ff, 0x0750000f    ; 00508: s_mov_b32 s8, 0x750000f
    dd 0xbea201eb    ; 00510: s_mov_b64 s[34:35], src_shared_base
    dd 0x9609ff1a, 0x00006600    ; 00514: s_mul_i32 s9, s26, 0x6600
    dd 0x818d1861    ; 0051c: s_sub_co_i32 s13, s97, s24
    dd 0xbe8c00b0    ; 00520: s_mov_b32 s12, 48
    dd 0x86199f18    ; 00524: s_ashr_i32 s25, s24, 31
    dd 0x8492810a    ; 00528: s_lshl_b64 s[18:19], s[10:11], 1
    dd 0xa9a8ff1c, 0x00001100    ; 0052c: s_add_nc_u64 s[40:41], s[28:29], 0x1100
    dd 0x8122ff09, 0x00018400    ; 00534: s_add_co_i32 s34, s9, 0x18400
    dd 0xbe890001    ; 0053c: s_mov_b32 s9, s1
    dd 0x890ab00d    ; 00540: s_min_i32 s10, s13, 48
    dd 0xbe8b0001    ; 00544: s_mov_b32 s11, s1
    dd 0xaa94ff18, 0x00002800    ; 00548: s_mul_u64 s[20:21], s[24:25], 0x2800
    dd 0xbe8d0005    ; 00550: s_mov_b32 s13, s5
    dd 0x840a900a    ; 00554: s_lshl_b32 s10, s10, 16
    dd 0xbe8e0006    ; 00558: s_mov_b32 s14, s6
    dd 0xbe8f0007    ; 0055c: s_mov_b32 s15, s7
    dd 0xa9941452    ; 00560: s_add_nc_u64 s[20:21], s[82:83], s[20:21]
    dd 0xbf870009    ; 00564: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9a41214    ; 00568: s_add_nc_u64 s[36:37], s[20:21], s[18:19]
    dd 0xa9a6ff22, 0x00003300    ; 0056c: s_add_nc_u64 s[38:39], s[34:35], 0x3300
    dd 0xbe910022    ; 00574: s_mov_b32 s17, s34
    dd 0x8b13ff25, 0x01ffffff    ; 00578: s_and_b32 s19, s37, 0x1ffffff
    dd 0xbe920024    ; 00580: s_mov_b32 s18, s36
    dd 0xbe93129f    ; 00584: s_bitset1_b32 s19, 31
    dd 0x36020090    ; 00588: v_and_b32_e32 v1, 16, v0
    dd 0xbfcb000a    ; 0058c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0810    ; 00590: tensor_load_to_lds s[16:19], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 0059c: v_nop
    dd 0xbe910028    ; 005a0: s_mov_b32 s17, s40
    dd 0xa992ff1e, 0x00000100    ; 005a4: s_add_nc_u64 s[18:19], s[30:31], 0x100
    dd 0xbf88ff83    ; 005ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160464ff, 0x00000110    ; 005b0: v_mul_u32_u24_e32 v2, 0x110, v50
    dd 0x8b13ff13, 0x01ffffff    ; 005b8: s_and_b32 s19, s19, 0x1ffffff
    dd 0x30020281    ; 005c0: v_lshlrev_b32_e32 v1, 1, v1
    dd 0xbe93129f    ; 005c4: s_bitset1_b32 s19, 31
    dd 0xbfcb000a    ; 005c8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0010    ; 005cc: tensor_load_to_lds s[16:19], s[0:7]
    dd 0x7e000000    ; 005d8: v_nop
    dd 0xbe910026    ; 005dc: s_mov_b32 s17, s38
    dd 0xa992ff24, 0x00000100    ; 005e0: s_add_nc_u64 s[18:19], s[36:37], 0x100
    dd 0xd655001d, 0x0406042f    ; 005e8: v_add3_u32 v29, s47, v2, v1
    dd 0x8b13ff13, 0x01ffffff    ; 005f0: s_and_b32 s19, s19, 0x1ffffff
    dd 0xd6550001, 0x04060422    ; 005f8: v_add3_u32 v1, s34, v2, v1
    dd 0xbe93129f    ; 00600: s_bitset1_b32 s19, 31
    dd 0xbfcb000a    ; 00604: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0810    ; 00608: tensor_load_to_lds s[16:19], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 00614: v_nop
    dd 0xbfcb0002    ; 00618: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 0061c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0x0e000001    ; 00620: ds_load_b128 v[14:17], v1 offset:16
    dd 0xdbfc7400, 0x1e00001d    ; 00628: ds_load_b128 v[30:33], v29 offset:29696
    dd 0xdbfc7410, 0x2200001d    ; 00630: ds_load_b128 v[34:37], v29 offset:29712
    dd 0xdbfc0000, 0x0a000001    ; 00638: ds_load_b128 v[10:13], v1
    dd 0xdbfc1100, 0x12000001    ; 00640: ds_load_b128 v[18:21], v1 offset:4352
    dd 0xdbfc1110, 0x16000001    ; 00648: ds_load_b128 v[22:25], v1 offset:4368
    dd 0xdbfc2200, 0x26000001    ; 00650: ds_load_b128 v[38:41], v1 offset:8704
    dd 0xdbfc2210, 0x2a000001    ; 00658: ds_load_b128 v[42:45], v1 offset:8720
    dd 0xdbfc0040, 0x34000001    ; 00660: ds_load_b128 v[52:55], v1 offset:64
    dd 0xdbfc0050, 0x38000001    ; 00668: ds_load_b128 v[56:59], v1 offset:80
    dd 0xdbfc7440, 0x3c00001d    ; 00670: ds_load_b128 v[60:63], v29 offset:29760
    dd 0xdbfc7450, 0x4000001d    ; 00678: ds_load_b128 v[64:67], v29 offset:29776
    dd 0xdbfc1150, 0x48000001    ; 00680: ds_load_b128 v[72:75], v1 offset:4432
    dd 0xdbfc1140, 0x44000001    ; 00688: ds_load_b128 v[68:71], v1 offset:4416
    dd 0xdbfc2250, 0x50000001    ; 00690: ds_load_b128 v[80:83], v1 offset:8784
    dd 0xdbfc2240, 0x4c000001    ; 00698: ds_load_b128 v[76:79], v1 offset:8768
    dd 0xdbfc7490, 0x5800001d    ; 006a0: ds_load_b128 v[88:91], v29 offset:29840
    dd 0xdbfc7480, 0x5400001d    ; 006a8: ds_load_b128 v[84:87], v29 offset:29824
    dd 0xdbfc0090, 0x60000001    ; 006b0: ds_load_b128 v[96:99], v1 offset:144
    dd 0xbfc6000f    ; 006b8: s_wait_dscnt 0xf
    dd 0xcc620002, 0x1a023d0a    ; 006bc: v_wmma_f32_16x16x32_bf16 v[2:9], v[10:17], v[30:37], 0
    dd 0xdbfc0080, 0x5c000001    ; 006c4: ds_load_b128 v[92:95], v1 offset:128
    dd 0xdbfc1190, 0x68000001    ; 006cc: ds_load_b128 v[104:107], v1 offset:4496
    dd 0xdbfc1180, 0x64000001    ; 006d4: ds_load_b128 v[100:103], v1 offset:4480
    dd 0xdbfc2290, 0x70000001    ; 006dc: ds_load_b128 v[112:115], v1 offset:8848
    dd 0xdbfc2280, 0x6c000001    ; 006e4: ds_load_b128 v[108:111], v1 offset:8832
    dd 0xdbfc74d0, 0x7800001d    ; 006ec: ds_load_b128 v[120:123], v29 offset:29904
    dd 0xdbfc74c0, 0x7400001d    ; 006f4: ds_load_b128 v[116:119], v29 offset:29888
    dd 0xbfc60014    ; 006fc: s_wait_dscnt 0x14
    dd 0xcc62000a, 0x1a023d12    ; 00700: v_wmma_f32_16x16x32_bf16 v[10:17], v[18:25], v[30:37], 0
    dd 0xdbfc00d0, 0x80000001    ; 00708: ds_load_b128 v[128:131], v1 offset:208
    dd 0xdbfc00c0, 0x7c000001    ; 00710: ds_load_b128 v[124:127], v1 offset:192
    dd 0xdbfc11d0, 0x88000001    ; 00718: ds_load_b128 v[136:139], v1 offset:4560
    dd 0xdbfc11c0, 0x84000001    ; 00720: ds_load_b128 v[132:135], v1 offset:4544
    dd 0xdbfc22d0, 0x90000001    ; 00728: ds_load_b128 v[144:147], v1 offset:8912
    dd 0xdbfc22c0, 0x8c000001    ; 00730: ds_load_b128 v[140:143], v1 offset:8896
    dd 0xbfc60018    ; 00738: s_wait_dscnt 0x18
    dd 0xcc620012, 0x1a023d26    ; 0073c: v_wmma_f32_16x16x32_bf16 v[18:25], v[38:45], v[30:37], 0
    dd 0xbfc60014    ; 00744: s_wait_dscnt 0x14
    dd 0xcc620002, 0x1c0a7934    ; 00748: v_wmma_f32_16x16x32_bf16 v[2:9], v[52:59], v[60:67], v[2:9]
    dd 0xbfc60012    ; 00750: s_wait_dscnt 0x12
    dd 0xcc62000a, 0x1c2a7944    ; 00754: v_wmma_f32_16x16x32_bf16 v[10:17], v[68:75], v[60:67], v[10:17]
    dd 0xbfc60010    ; 0075c: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00760: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620012, 0x1c4a794c    ; 00764: v_wmma_f32_16x16x32_bf16 v[18:25], v[76:83], v[60:67], v[18:25]
    dd 0xbfc6000c    ; 0076c: s_wait_dscnt 0xc
    dd 0xcc620002, 0x1c0aa95c    ; 00770: v_wmma_f32_16x16x32_bf16 v[2:9], v[92:99], v[84:91], v[2:9]
    dd 0xbfc6000a    ; 00778: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 0077c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62000a, 0x1c2aa964    ; 00780: v_wmma_f32_16x16x32_bf16 v[10:17], v[100:107], v[84:91], v[10:17]
    dd 0xbfc60008    ; 00788: s_wait_dscnt 0x8
    dd 0xcc620012, 0x1c4aa96c    ; 0078c: v_wmma_f32_16x16x32_bf16 v[18:25], v[108:115], v[84:91], v[18:25]
    dd 0xbfc60004    ; 00794: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00798: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620002, 0x1c0ae97c    ; 0079c: v_wmma_f32_16x16x32_bf16 v[2:9], v[124:131], v[116:123], v[2:9]
    dd 0xbfc60002    ; 007a4: s_wait_dscnt 0x2
    dd 0xcc62000a, 0x1c2ae984    ; 007a8: v_wmma_f32_16x16x32_bf16 v[10:17], v[132:139], v[116:123], v[10:17]
    dd 0xbfc60000    ; 007b0: s_wait_dscnt 0x0
    dd 0xbf8704d7    ; 007b4: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcc620012, 0x1c4ae98c    ; 007b8: v_wmma_f32_16x16x32_bf16 v[18:25], v[140:147], v[116:123], v[18:25]
    dd 0xbfc60000    ; 007c0: s_wait_dscnt 0x0
    dd 0xa992ff1e, 0x00000200    ; 007c4: s_add_nc_u64 s[18:19], s[30:31], 0x200
    dd 0xbe91001c    ; 007cc: s_mov_b32 s17, s28
    dd 0x8b09ff13, 0x01ffffff    ; 007d0: s_and_b32 s9, s19, 0x1ffffff
    dd 0x8c13ff09, 0x80000000    ; 007d8: s_or_b32 s19, s9, 0x80000000
    dd 0x8b097e2d    ; 007e0: s_and_b32 s9, s45, exec_lo
    dd 0xd0710001, 0x7c000000, 0x7c7c0010    ; 007e4: tensor_load_to_lds s[16:19], s[0:7]
    dd 0x7e000000    ; 007f0: v_nop
    dd 0xbfa10007    ; 007f4: s_cbranch_scc0 7
    dd 0xbf068080    ; 007f8: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 007fc: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00800: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00804: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00808: s_barrier_signal -3
    dd 0xbf94fffd    ; 0080c: s_barrier_wait 0xfffd
    dd 0xbe800008    ; 00810: s_mov_b32 s0, s8
    dd 0xbe950022    ; 00814: s_mov_b32 s21, s34
    dd 0xbeb00000    ; 00818: s_mov_b32 s48, s0
    dd 0xbeb2000a    ; 0081c: s_mov_b32 s50, s10
    dd 0xbeb4000c    ; 00820: s_mov_b32 s52, s12
    dd 0xa996ff24, 0x00000200    ; 00824: s_add_nc_u64 s[22:23], s[36:37], 0x200
    dd 0xbe940081    ; 0082c: s_mov_b32 s20, 1
    dd 0xbeb70007    ; 00830: s_mov_b32 s55, s7
    dd 0xbeb60006    ; 00834: s_mov_b32 s54, s6
    dd 0xbeb50005    ; 00838: s_mov_b32 s53, s5
    dd 0xbeb10001    ; 0083c: s_mov_b32 s49, s1
    dd 0xbeb30001    ; 00840: s_mov_b32 s51, s1
    dd 0x8b00ff17, 0x01ffffff    ; 00844: s_and_b32 s0, s23, 0x1ffffff
    dd 0xbf870009    ; 0084c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c17ff00, 0x80000000    ; 00850: s_or_b32 s23, s0, 0x80000000
    dd 0xbfcb000a    ; 00858: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c3014    ; 0085c: tensor_load_to_lds s[20:23], s[48:55] th:TH_LOAD_NT
    dd 0x7e000000    ; 00868: v_nop
    dd 0xbfcb0002    ; 0086c: s_wait_tensorcnt 0x2
    dd 0xbf889f9f    ; 00870: s_wait_alu depctr_va_vdst(9)
    dd 0xdbfc3310, 0x22000001    ; 00874: ds_load_b128 v[34:37], v1 offset:13072
    dd 0xdbfc8500, 0x2600001d    ; 0087c: ds_load_b128 v[38:41], v29 offset:34048
    dd 0xdbfc8510, 0x2a00001d    ; 00884: ds_load_b128 v[42:45], v29 offset:34064
    dd 0xdbfc3300, 0x1e000001    ; 0088c: ds_load_b128 v[30:33], v1 offset:13056
    dd 0xbf888f9f    ; 00894: s_wait_alu depctr_va_vdst(8)
    dd 0xdbfc4400, 0x34000001    ; 00898: ds_load_b128 v[52:55], v1 offset:17408
    dd 0xdbfc4410, 0x38000001    ; 008a0: ds_load_b128 v[56:59], v1 offset:17424
    dd 0xbf886f9f    ; 008a8: s_wait_alu depctr_va_vdst(6)
    dd 0xdbfc5500, 0x3c000001    ; 008ac: ds_load_b128 v[60:63], v1 offset:21760
    dd 0xdbfc5510, 0x40000001    ; 008b4: ds_load_b128 v[64:67], v1 offset:21776
    dd 0xdbfc3340, 0x44000001    ; 008bc: ds_load_b128 v[68:71], v1 offset:13120
    dd 0xdbfc3350, 0x48000001    ; 008c4: ds_load_b128 v[72:75], v1 offset:13136
    dd 0xdbfc8540, 0x4c00001d    ; 008cc: ds_load_b128 v[76:79], v29 offset:34112
    dd 0xdbfc8550, 0x5000001d    ; 008d4: ds_load_b128 v[80:83], v29 offset:34128
    dd 0xbf883f9f    ; 008dc: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc4450, 0x58000001    ; 008e0: ds_load_b128 v[88:91], v1 offset:17488
    dd 0xdbfc4440, 0x54000001    ; 008e8: ds_load_b128 v[84:87], v1 offset:17472
    dd 0xdbfc5550, 0x60000001    ; 008f0: ds_load_b128 v[96:99], v1 offset:21840
    dd 0xdbfc5540, 0x5c000001    ; 008f8: ds_load_b128 v[92:95], v1 offset:21824
    dd 0xdbfc8590, 0x6800001d    ; 00900: ds_load_b128 v[104:107], v29 offset:34192
    dd 0xdbfc8580, 0x6400001d    ; 00908: ds_load_b128 v[100:103], v29 offset:34176
    dd 0xdbfc3390, 0x70000001    ; 00910: ds_load_b128 v[112:115], v1 offset:13200
    dd 0xbfc6000f    ; 00918: s_wait_dscnt 0xf
    dd 0xcc620002, 0x1c0a4d1e    ; 0091c: v_wmma_f32_16x16x32_bf16 v[2:9], v[30:37], v[38:45], v[2:9]
    dd 0xdbfc3380, 0x6c000001    ; 00924: ds_load_b128 v[108:111], v1 offset:13184
    dd 0xbf881f9f    ; 0092c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc4490, 0x78000001    ; 00930: ds_load_b128 v[120:123], v1 offset:17552
    dd 0xdbfc4480, 0x74000001    ; 00938: ds_load_b128 v[116:119], v1 offset:17536
    dd 0xdbfc5590, 0x80000001    ; 00940: ds_load_b128 v[128:131], v1 offset:21904
    dd 0xdbfc5580, 0x7c000001    ; 00948: ds_load_b128 v[124:127], v1 offset:21888
    dd 0xdbfc85d0, 0x8800001d    ; 00950: ds_load_b128 v[136:139], v29 offset:34256
    dd 0xdbfc85c0, 0x8400001d    ; 00958: ds_load_b128 v[132:135], v29 offset:34240
    dd 0xbfc60014    ; 00960: s_wait_dscnt 0x14
    dd 0xcc62000a, 0x1c2a4d34    ; 00964: v_wmma_f32_16x16x32_bf16 v[10:17], v[52:59], v[38:45], v[10:17]
    dd 0xdbfc33d0, 0x90000001    ; 0096c: ds_load_b128 v[144:147], v1 offset:13264
    dd 0xdbfc33c0, 0x8c000001    ; 00974: ds_load_b128 v[140:143], v1 offset:13248
    dd 0xdbfc44d0, 0x98000001    ; 0097c: ds_load_b128 v[152:155], v1 offset:17616
    dd 0xdbfc44c0, 0x94000001    ; 00984: ds_load_b128 v[148:151], v1 offset:17600
    dd 0xbf881f9f    ; 0098c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc55d0, 0x22000001    ; 00990: ds_load_b128 v[34:37], v1 offset:21968
    dd 0xdbfc55c0, 0x1e000001    ; 00998: ds_load_b128 v[30:33], v1 offset:21952
    dd 0xbfc60018    ; 009a0: s_wait_dscnt 0x18
    dd 0xcc620012, 0x1c4a4d3c    ; 009a4: v_wmma_f32_16x16x32_bf16 v[18:25], v[60:67], v[38:45], v[18:25]
    dd 0xbfc60014    ; 009ac: s_wait_dscnt 0x14
    dd 0xcc620002, 0x1c0a9944    ; 009b0: v_wmma_f32_16x16x32_bf16 v[2:9], v[68:75], v[76:83], v[2:9]
    dd 0xbfc60012    ; 009b8: s_wait_dscnt 0x12
    dd 0xcc62000a, 0x1c2a9954    ; 009bc: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc60010    ; 009c4: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 009c8: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620012, 0x1c4a995c    ; 009cc: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc6000c    ; 009d4: s_wait_dscnt 0xc
    dd 0xcc620002, 0x1c0ac96c    ; 009d8: v_wmma_f32_16x16x32_bf16 v[2:9], v[108:115], v[100:107], v[2:9]
    dd 0xbfc6000a    ; 009e0: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 009e4: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62000a, 0x1c2ac974    ; 009e8: v_wmma_f32_16x16x32_bf16 v[10:17], v[116:123], v[100:107], v[10:17]
    dd 0xbfc60008    ; 009f0: s_wait_dscnt 0x8
    dd 0xcc620012, 0x1c4ac97c    ; 009f4: v_wmma_f32_16x16x32_bf16 v[18:25], v[124:131], v[100:107], v[18:25]
    dd 0xbfc60004    ; 009fc: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00a00: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620002, 0x1c0b098c    ; 00a04: v_wmma_f32_16x16x32_bf16 v[2:9], v[140:147], v[132:139], v[2:9]
    dd 0xbfc60002    ; 00a0c: s_wait_dscnt 0x2
    dd 0xcc62000a, 0x1c2b0994    ; 00a10: v_wmma_f32_16x16x32_bf16 v[10:17], v[148:155], v[132:139], v[10:17]
    dd 0xbfc60000    ; 00a18: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00a1c: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620012, 0x1c4b091e    ; 00a20: v_wmma_f32_16x16x32_bf16 v[18:25], v[30:37], v[132:139], v[18:25]
    dd 0xbfc60000    ; 00a28: s_wait_dscnt 0x0
    dd 0xa996ff1e, 0x00000300    ; 00a2c: s_add_nc_u64 s[22:23], s[30:31], 0x300
    dd 0xbe8000ff, 0x07500000    ; 00a34: s_mov_b32 s0, 0x7500000
    dd 0x8b03ff17, 0x01ffffff    ; 00a3c: s_and_b32 s3, s23, 0x1ffffff
    dd 0xbe950028    ; 00a44: s_mov_b32 s21, s40
    dd 0x8c17ff03, 0x80000000    ; 00a48: s_or_b32 s23, s3, 0x80000000
    dd 0xbe830001    ; 00a50: s_mov_b32 s3, s1
    dd 0x8b097e2d    ; 00a54: s_and_b32 s9, s45, exec_lo
    dd 0xd0710001, 0x7c000000, 0x7c7c0014    ; 00a58: tensor_load_to_lds s[20:23], s[0:7]
    dd 0x7e000000    ; 00a64: v_nop
    dd 0xbe8c0000    ; 00a68: s_mov_b32 s12, s0
    dd 0xbfa10007    ; 00a6c: s_cbranch_scc0 7
    dd 0xbf068080    ; 00a70: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 00a74: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00a78: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00a7c: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00a80: s_barrier_signal -3
    dd 0xbf94fffd    ; 00a84: s_barrier_wait 0xfffd
    dd 0xbe8c0008    ; 00a88: s_mov_b32 s12, s8
    dd 0xbe950026    ; 00a8c: s_mov_b32 s21, s38
    dd 0xbe8d0001    ; 00a90: s_mov_b32 s13, s1
    dd 0xbe8e000a    ; 00a94: s_mov_b32 s14, s10
    dd 0xbe8f0001    ; 00a98: s_mov_b32 s15, s1
    dd 0xbe910005    ; 00a9c: s_mov_b32 s17, s5
    dd 0xbe920006    ; 00aa0: s_mov_b32 s18, s6
    dd 0xbe930007    ; 00aa4: s_mov_b32 s19, s7
    dd 0xa996ff24, 0x00000300    ; 00aa8: s_add_nc_u64 s[22:23], s[36:37], 0x300
    dd 0xbe9000b0    ; 00ab0: s_mov_b32 s16, 48
    dd 0x8b09ff17, 0x01ffffff    ; 00ab4: s_and_b32 s9, s23, 0x1ffffff
    dd 0xbf870009    ; 00abc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c17ff09, 0x80000000    ; 00ac0: s_or_b32 s23, s9, 0x80000000
    dd 0xbfcb000a    ; 00ac8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 00acc: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 00ad8: v_nop
    dd 0xbfcb0002    ; 00adc: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00ae0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0x22000001    ; 00ae4: ds_load_b128 v[34:37], v1 offset:16
    dd 0xdbfc7400, 0x2600001d    ; 00aec: ds_load_b128 v[38:41], v29 offset:29696
    dd 0xdbfc7410, 0x2a00001d    ; 00af4: ds_load_b128 v[42:45], v29 offset:29712
    dd 0xdbfc0000, 0x1e000001    ; 00afc: ds_load_b128 v[30:33], v1
    dd 0xdbfc1100, 0x34000001    ; 00b04: ds_load_b128 v[52:55], v1 offset:4352
    dd 0xdbfc1110, 0x38000001    ; 00b0c: ds_load_b128 v[56:59], v1 offset:4368
    dd 0xdbfc2200, 0x3c000001    ; 00b14: ds_load_b128 v[60:63], v1 offset:8704
    dd 0xdbfc2210, 0x40000001    ; 00b1c: ds_load_b128 v[64:67], v1 offset:8720
    dd 0xdbfc0040, 0x44000001    ; 00b24: ds_load_b128 v[68:71], v1 offset:64
    dd 0xdbfc0050, 0x48000001    ; 00b2c: ds_load_b128 v[72:75], v1 offset:80
    dd 0xdbfc7440, 0x4c00001d    ; 00b34: ds_load_b128 v[76:79], v29 offset:29760
    dd 0xdbfc7450, 0x5000001d    ; 00b3c: ds_load_b128 v[80:83], v29 offset:29776
    dd 0xdbfc1150, 0x58000001    ; 00b44: ds_load_b128 v[88:91], v1 offset:4432
    dd 0xdbfc1140, 0x54000001    ; 00b4c: ds_load_b128 v[84:87], v1 offset:4416
    dd 0xdbfc2250, 0x60000001    ; 00b54: ds_load_b128 v[96:99], v1 offset:8784
    dd 0xdbfc2240, 0x5c000001    ; 00b5c: ds_load_b128 v[92:95], v1 offset:8768
    dd 0xdbfc7490, 0x6800001d    ; 00b64: ds_load_b128 v[104:107], v29 offset:29840
    dd 0xdbfc7480, 0x6400001d    ; 00b6c: ds_load_b128 v[100:103], v29 offset:29824
    dd 0xdbfc0090, 0x70000001    ; 00b74: ds_load_b128 v[112:115], v1 offset:144
    dd 0xbfc6000f    ; 00b7c: s_wait_dscnt 0xf
    dd 0xcc620002, 0x1c0a4d1e    ; 00b80: v_wmma_f32_16x16x32_bf16 v[2:9], v[30:37], v[38:45], v[2:9]
    dd 0xdbfc0080, 0x6c000001    ; 00b88: ds_load_b128 v[108:111], v1 offset:128
    dd 0xbf880f9f    ; 00b90: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x22000001    ; 00b94: ds_load_b128 v[34:37], v1 offset:4496
    dd 0xdbfc1180, 0x1e000001    ; 00b9c: ds_load_b128 v[30:33], v1 offset:4480
    dd 0xdbfc2290, 0x78000001    ; 00ba4: ds_load_b128 v[120:123], v1 offset:8848
    dd 0xdbfc2280, 0x74000001    ; 00bac: ds_load_b128 v[116:119], v1 offset:8832
    dd 0xdbfc74d0, 0x8000001d    ; 00bb4: ds_load_b128 v[128:131], v29 offset:29904
    dd 0xdbfc74c0, 0x7c00001d    ; 00bbc: ds_load_b128 v[124:127], v29 offset:29888
    dd 0xbfc60014    ; 00bc4: s_wait_dscnt 0x14
    dd 0xcc62000a, 0x1c2a4d34    ; 00bc8: v_wmma_f32_16x16x32_bf16 v[10:17], v[52:59], v[38:45], v[10:17]
    dd 0xbf880f9f    ; 00bd0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x38000001    ; 00bd4: ds_load_b128 v[56:59], v1 offset:208
    dd 0xdbfc00c0, 0x34000001    ; 00bdc: ds_load_b128 v[52:55], v1 offset:192
    dd 0xdbfc11d0, 0x88000001    ; 00be4: ds_load_b128 v[136:139], v1 offset:4560
    dd 0xdbfc11c0, 0x84000001    ; 00bec: ds_load_b128 v[132:135], v1 offset:4544
    dd 0xdbfc22d0, 0x90000001    ; 00bf4: ds_load_b128 v[144:147], v1 offset:8912
    dd 0xdbfc22c0, 0x8c000001    ; 00bfc: ds_load_b128 v[140:143], v1 offset:8896
    dd 0xbfc60018    ; 00c04: s_wait_dscnt 0x18
    dd 0xcc620012, 0x1c4a4d3c    ; 00c08: v_wmma_f32_16x16x32_bf16 v[18:25], v[60:67], v[38:45], v[18:25]
    dd 0xbfc60014    ; 00c10: s_wait_dscnt 0x14
    dd 0xcc620002, 0x1c0a9944    ; 00c14: v_wmma_f32_16x16x32_bf16 v[2:9], v[68:75], v[76:83], v[2:9]
    dd 0xbfc60012    ; 00c1c: s_wait_dscnt 0x12
    dd 0xcc62000a, 0x1c2a9954    ; 00c20: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc60010    ; 00c28: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00c2c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620012, 0x1c4a995c    ; 00c30: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc6000c    ; 00c38: s_wait_dscnt 0xc
    dd 0xcc620002, 0x1c0ac96c    ; 00c3c: v_wmma_f32_16x16x32_bf16 v[2:9], v[108:115], v[100:107], v[2:9]
    dd 0xbfc6000a    ; 00c44: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00c48: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62000a, 0x1c2ac91e    ; 00c4c: v_wmma_f32_16x16x32_bf16 v[10:17], v[30:37], v[100:107], v[10:17]
    dd 0xbfc60008    ; 00c54: s_wait_dscnt 0x8
    dd 0xcc620012, 0x1c4ac974    ; 00c58: v_wmma_f32_16x16x32_bf16 v[18:25], v[116:123], v[100:107], v[18:25]
    dd 0xbfc60004    ; 00c60: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00c64: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620002, 0x1c0af934    ; 00c68: v_wmma_f32_16x16x32_bf16 v[2:9], v[52:59], v[124:131], v[2:9]
    dd 0xbfc60002    ; 00c70: s_wait_dscnt 0x2
    dd 0xcc62000a, 0x1c2af984    ; 00c74: v_wmma_f32_16x16x32_bf16 v[10:17], v[132:139], v[124:131], v[10:17]
    dd 0xbfc60000    ; 00c7c: s_wait_dscnt 0x0
    dd 0xbf8704d7    ; 00c80: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcc620012, 0x1c4af98c    ; 00c84: v_wmma_f32_16x16x32_bf16 v[18:25], v[140:147], v[124:131], v[18:25]
    dd 0xbfc60000    ; 00c8c: s_wait_dscnt 0x0
    dd 0xa996ff1e, 0x00000400    ; 00c90: s_add_nc_u64 s[22:23], s[30:31], 0x400
    dd 0xbe95001c    ; 00c98: s_mov_b32 s21, s28
    dd 0x8b09ff17, 0x01ffffff    ; 00c9c: s_and_b32 s9, s23, 0x1ffffff
    dd 0x8c17ff09, 0x80000000    ; 00ca4: s_or_b32 s23, s9, 0x80000000
    dd 0x8b097e2d    ; 00cac: s_and_b32 s9, s45, exec_lo
    dd 0xd0710001, 0x7c000000, 0x7c7c0014    ; 00cb0: tensor_load_to_lds s[20:23], s[0:7]
    dd 0x7e000000    ; 00cbc: v_nop
    dd 0xbfa10007    ; 00cc0: s_cbranch_scc0 7
    dd 0xbf068080    ; 00cc4: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 00cc8: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00ccc: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00cd0: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00cd4: s_barrier_signal -3
    dd 0xbf94fffd    ; 00cd8: s_barrier_wait 0xfffd
    dd 0xbe800008    ; 00cdc: s_mov_b32 s0, s8
    dd 0xbe8d0022    ; 00ce0: s_mov_b32 s13, s34
    dd 0xa98eff24, 0x00000400    ; 00ce4: s_add_nc_u64 s[14:15], s[36:37], 0x400
    dd 0xbe82000a    ; 00cec: s_mov_b32 s2, s10
    dd 0xbe8c0081    ; 00cf0: s_mov_b32 s12, 1
    dd 0xbe840010    ; 00cf4: s_mov_b32 s4, s16
    dd 0x8b08ff0f, 0x01ffffff    ; 00cf8: s_and_b32 s8, s15, 0x1ffffff
    dd 0xbe830001    ; 00d00: s_mov_b32 s3, s1
    dd 0x8c0fff08, 0x80000000    ; 00d04: s_or_b32 s15, s8, 0x80000000
    dd 0xbfcb000a    ; 00d0c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c000c    ; 00d10: tensor_load_to_lds s[12:15], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00d1c: v_nop
    dd 0xbfcb0002    ; 00d20: s_wait_tensorcnt 0x2
    dd 0xbf884f9f    ; 00d24: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc3310, 0x22000001    ; 00d28: ds_load_b128 v[34:37], v1 offset:13072
    dd 0xdbfc8500, 0x2600001d    ; 00d30: ds_load_b128 v[38:41], v29 offset:34048
    dd 0xdbfc8510, 0x2a00001d    ; 00d38: ds_load_b128 v[42:45], v29 offset:34064
    dd 0xdbfc3300, 0x1e000001    ; 00d40: ds_load_b128 v[30:33], v1 offset:13056
    dd 0xbf882f9f    ; 00d48: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc4400, 0x34000001    ; 00d4c: ds_load_b128 v[52:55], v1 offset:17408
    dd 0xdbfc4410, 0x38000001    ; 00d54: ds_load_b128 v[56:59], v1 offset:17424
    dd 0xdbfc5500, 0x3c000001    ; 00d5c: ds_load_b128 v[60:63], v1 offset:21760
    dd 0xdbfc5510, 0x40000001    ; 00d64: ds_load_b128 v[64:67], v1 offset:21776
    dd 0xdbfc3340, 0x44000001    ; 00d6c: ds_load_b128 v[68:71], v1 offset:13120
    dd 0xdbfc3350, 0x48000001    ; 00d74: ds_load_b128 v[72:75], v1 offset:13136
    dd 0xdbfc8540, 0x4c00001d    ; 00d7c: ds_load_b128 v[76:79], v29 offset:34112
    dd 0xdbfc8550, 0x5000001d    ; 00d84: ds_load_b128 v[80:83], v29 offset:34128
    dd 0xdbfc4450, 0x58000001    ; 00d8c: ds_load_b128 v[88:91], v1 offset:17488
    dd 0xdbfc4440, 0x54000001    ; 00d94: ds_load_b128 v[84:87], v1 offset:17472
    dd 0xdbfc5550, 0x60000001    ; 00d9c: ds_load_b128 v[96:99], v1 offset:21840
    dd 0xdbfc5540, 0x5c000001    ; 00da4: ds_load_b128 v[92:95], v1 offset:21824
    dd 0xdbfc8590, 0x6800001d    ; 00dac: ds_load_b128 v[104:107], v29 offset:34192
    dd 0xdbfc8580, 0x6400001d    ; 00db4: ds_load_b128 v[100:103], v29 offset:34176
    dd 0xdbfc3390, 0x70000001    ; 00dbc: ds_load_b128 v[112:115], v1 offset:13200
    dd 0xbfc6000f    ; 00dc4: s_wait_dscnt 0xf
    dd 0xcc620002, 0x1c0a4d1e    ; 00dc8: v_wmma_f32_16x16x32_bf16 v[2:9], v[30:37], v[38:45], v[2:9]
    dd 0xdbfc3380, 0x6c000001    ; 00dd0: ds_load_b128 v[108:111], v1 offset:13184
    dd 0xbf880f9f    ; 00dd8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4490, 0x22000001    ; 00ddc: ds_load_b128 v[34:37], v1 offset:17552
    dd 0xdbfc4480, 0x1e000001    ; 00de4: ds_load_b128 v[30:33], v1 offset:17536
    dd 0xdbfc5590, 0x78000001    ; 00dec: ds_load_b128 v[120:123], v1 offset:21904
    dd 0xdbfc5580, 0x74000001    ; 00df4: ds_load_b128 v[116:119], v1 offset:21888
    dd 0xdbfc85d0, 0x8000001d    ; 00dfc: ds_load_b128 v[128:131], v29 offset:34256
    dd 0xdbfc85c0, 0x7c00001d    ; 00e04: ds_load_b128 v[124:127], v29 offset:34240
    dd 0xbfc60014    ; 00e0c: s_wait_dscnt 0x14
    dd 0xcc62000a, 0x1c2a4d34    ; 00e10: v_wmma_f32_16x16x32_bf16 v[10:17], v[52:59], v[38:45], v[10:17]
    dd 0xbf880f9f    ; 00e18: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc33d0, 0x38000001    ; 00e1c: ds_load_b128 v[56:59], v1 offset:13264
    dd 0xdbfc33c0, 0x34000001    ; 00e24: ds_load_b128 v[52:55], v1 offset:13248
    dd 0xdbfc44d0, 0x88000001    ; 00e2c: ds_load_b128 v[136:139], v1 offset:17616
    dd 0xdbfc44c0, 0x84000001    ; 00e34: ds_load_b128 v[132:135], v1 offset:17600
    dd 0xdbfc55d0, 0x90000001    ; 00e3c: ds_load_b128 v[144:147], v1 offset:21968
    dd 0xdbfc55c0, 0x8c000001    ; 00e44: ds_load_b128 v[140:143], v1 offset:21952
    dd 0xbfc60018    ; 00e4c: s_wait_dscnt 0x18
    dd 0xcc620012, 0x1c4a4d3c    ; 00e50: v_wmma_f32_16x16x32_bf16 v[18:25], v[60:67], v[38:45], v[18:25]
    dd 0xbfc60014    ; 00e58: s_wait_dscnt 0x14
    dd 0xcc620002, 0x1c0a9944    ; 00e5c: v_wmma_f32_16x16x32_bf16 v[2:9], v[68:75], v[76:83], v[2:9]
    dd 0xbfc60012    ; 00e64: s_wait_dscnt 0x12
    dd 0xcc62000a, 0x1c2a9954    ; 00e68: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc60010    ; 00e70: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00e74: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620012, 0x1c4a995c    ; 00e78: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc6000c    ; 00e80: s_wait_dscnt 0xc
    dd 0xcc620002, 0x1c0ac96c    ; 00e84: v_wmma_f32_16x16x32_bf16 v[2:9], v[108:115], v[100:107], v[2:9]
    dd 0xbfc6000a    ; 00e8c: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00e90: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62000a, 0x1c2ac91e    ; 00e94: v_wmma_f32_16x16x32_bf16 v[10:17], v[30:37], v[100:107], v[10:17]
    dd 0xbfc60008    ; 00e9c: s_wait_dscnt 0x8
    dd 0xcc620012, 0x1c4ac974    ; 00ea0: v_wmma_f32_16x16x32_bf16 v[18:25], v[116:123], v[100:107], v[18:25]
    dd 0xbfc60004    ; 00ea8: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00eac: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620002, 0x1c0af934    ; 00eb0: v_wmma_f32_16x16x32_bf16 v[2:9], v[52:59], v[124:131], v[2:9]
    dd 0xbfc60002    ; 00eb8: s_wait_dscnt 0x2
    dd 0xcc62000a, 0x1c2af984    ; 00ebc: v_wmma_f32_16x16x32_bf16 v[10:17], v[132:139], v[124:131], v[10:17]
    dd 0xbfc60000    ; 00ec4: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00ec8: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc620012, 0x1c4af98c    ; 00ecc: v_wmma_f32_16x16x32_bf16 v[18:25], v[140:147], v[124:131], v[18:25]
    dd 0xbfcb0000    ; 00ed4: s_wait_tensorcnt 0x0
    dd 0xbf884f9f    ; 00ed8: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0010, 0x22000001    ; 00edc: ds_load_b128 v[34:37], v1 offset:16
    dd 0xdbfc7400, 0x2600001d    ; 00ee4: ds_load_b128 v[38:41], v29 offset:29696
    dd 0xdbfc7410, 0x2a00001d    ; 00eec: ds_load_b128 v[42:45], v29 offset:29712
    dd 0xdbfc0000, 0x1e000001    ; 00ef4: ds_load_b128 v[30:33], v1
    dd 0xbf882f9f    ; 00efc: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1100, 0x34000001    ; 00f00: ds_load_b128 v[52:55], v1 offset:4352
    dd 0xdbfc1110, 0x38000001    ; 00f08: ds_load_b128 v[56:59], v1 offset:4368
    dd 0xdbfc2200, 0x3c000001    ; 00f10: ds_load_b128 v[60:63], v1 offset:8704
    dd 0xdbfc2210, 0x40000001    ; 00f18: ds_load_b128 v[64:67], v1 offset:8720
    dd 0xdbfc0040, 0x44000001    ; 00f20: ds_load_b128 v[68:71], v1 offset:64
    dd 0xdbfc0050, 0x48000001    ; 00f28: ds_load_b128 v[72:75], v1 offset:80
    dd 0xdbfc7440, 0x4c00001d    ; 00f30: ds_load_b128 v[76:79], v29 offset:29760
    dd 0xdbfc7450, 0x5000001d    ; 00f38: ds_load_b128 v[80:83], v29 offset:29776
    dd 0xdbfc1150, 0x58000001    ; 00f40: ds_load_b128 v[88:91], v1 offset:4432
    dd 0xdbfc1140, 0x54000001    ; 00f48: ds_load_b128 v[84:87], v1 offset:4416
    dd 0xdbfc2250, 0x60000001    ; 00f50: ds_load_b128 v[96:99], v1 offset:8784
    dd 0xdbfc2240, 0x5c000001    ; 00f58: ds_load_b128 v[92:95], v1 offset:8768
    dd 0xdbfc7490, 0x6800001d    ; 00f60: ds_load_b128 v[104:107], v29 offset:29840
    dd 0xdbfc7480, 0x6400001d    ; 00f68: ds_load_b128 v[100:103], v29 offset:29824
    dd 0xdbfc0090, 0x70000001    ; 00f70: ds_load_b128 v[112:115], v1 offset:144
    dd 0xbfc6000f    ; 00f78: s_wait_dscnt 0xf
    dd 0xcc620002, 0x1c0a4d1e    ; 00f7c: v_wmma_f32_16x16x32_bf16 v[2:9], v[30:37], v[38:45], v[2:9]
    dd 0xdbfc0080, 0x6c000001    ; 00f84: ds_load_b128 v[108:111], v1 offset:128
    dd 0xbf880f9f    ; 00f8c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x22000001    ; 00f90: ds_load_b128 v[34:37], v1 offset:4496
    dd 0xdbfc1180, 0x1e000001    ; 00f98: ds_load_b128 v[30:33], v1 offset:4480
    dd 0xdbfc2290, 0x78000001    ; 00fa0: ds_load_b128 v[120:123], v1 offset:8848
    dd 0xdbfc2280, 0x74000001    ; 00fa8: ds_load_b128 v[116:119], v1 offset:8832
    dd 0xdbfc74d0, 0x8000001d    ; 00fb0: ds_load_b128 v[128:131], v29 offset:29904
    dd 0xdbfc74c0, 0x7c00001d    ; 00fb8: ds_load_b128 v[124:127], v29 offset:29888
    dd 0xbfc60014    ; 00fc0: s_wait_dscnt 0x14
    dd 0xcc62000a, 0x1c2a4d34    ; 00fc4: v_wmma_f32_16x16x32_bf16 v[10:17], v[52:59], v[38:45], v[10:17]
    dd 0xbf880f9f    ; 00fcc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x38000001    ; 00fd0: ds_load_b128 v[56:59], v1 offset:208
    dd 0xdbfc00c0, 0x34000001    ; 00fd8: ds_load_b128 v[52:55], v1 offset:192
    dd 0xdbfc11d0, 0x88000001    ; 00fe0: ds_load_b128 v[136:139], v1 offset:4560
    dd 0xdbfc11c0, 0x84000001    ; 00fe8: ds_load_b128 v[132:135], v1 offset:4544
    dd 0xdbfc22d0, 0x90000001    ; 00ff0: ds_load_b128 v[144:147], v1 offset:8912
    dd 0xdbfc22c0, 0x8c000001    ; 00ff8: ds_load_b128 v[140:143], v1 offset:8896
    dd 0xbfc60018    ; 01000: s_wait_dscnt 0x18
    dd 0xcc620012, 0x1c4a4d3c    ; 01004: v_wmma_f32_16x16x32_bf16 v[18:25], v[60:67], v[38:45], v[18:25]
    dd 0xbfc60014    ; 0100c: s_wait_dscnt 0x14
    dd 0xcc620002, 0x1c0a9944    ; 01010: v_wmma_f32_16x16x32_bf16 v[2:9], v[68:75], v[76:83], v[2:9]
    dd 0xbfc60012    ; 01018: s_wait_dscnt 0x12
    dd 0xcc62000a, 0x1c2a9954    ; 0101c: v_wmma_f32_16x16x32_bf16 v[10:17], v[84:91], v[76:83], v[10:17]
    dd 0xbfc60010    ; 01024: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 01028: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620012, 0x1c4a995c    ; 0102c: v_wmma_f32_16x16x32_bf16 v[18:25], v[92:99], v[76:83], v[18:25]
    dd 0xbfc6000c    ; 01034: s_wait_dscnt 0xc
    dd 0xcc620002, 0x1c0ac96c    ; 01038: v_wmma_f32_16x16x32_bf16 v[2:9], v[108:115], v[100:107], v[2:9]
    dd 0xbfc6000a    ; 01040: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 01044: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62000a, 0x1c2ac91e    ; 01048: v_wmma_f32_16x16x32_bf16 v[10:17], v[30:37], v[100:107], v[10:17]
    dd 0xbfc60008    ; 01050: s_wait_dscnt 0x8
    dd 0xcc620012, 0x1c4ac974    ; 01054: v_wmma_f32_16x16x32_bf16 v[18:25], v[116:123], v[100:107], v[18:25]
    dd 0xbfc60004    ; 0105c: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 01060: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620002, 0x1c0af934    ; 01064: v_wmma_f32_16x16x32_bf16 v[2:9], v[52:59], v[124:131], v[2:9]
    dd 0xbfc60002    ; 0106c: s_wait_dscnt 0x2
    dd 0xcc62000a, 0x1c2af984    ; 01070: v_wmma_f32_16x16x32_bf16 v[10:17], v[132:139], v[124:131], v[10:17]
    dd 0xbfc60000    ; 01078: s_wait_dscnt 0x0
    dd 0xbf8704d7    ; 0107c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcc620012, 0x1c4af98c    ; 01080: v_wmma_f32_16x16x32_bf16 v[18:25], v[140:147], v[124:131], v[18:25]
    dd 0xbf88ff83    ; 01088: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160264ff, 0x000000c4    ; 0108c: v_mul_u32_u24_e32 v1, 0xc4, v50
    dd 0x303a0081    ; 01094: v_lshlrev_b32_e32 v29, 1, v0
    dd 0x9600ff1a, 0xffffea40    ; 01098: s_mul_i32 s0, s26, 0xffffea40
    dd 0x812f002f    ; 010a0: s_add_co_i32 s47, s47, s0
    dd 0xbf870091    ; 010a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363a3aa0    ; 010a8: v_and_b32_e32 v29, 32, v29
    dd 0xd6550001, 0x0476022f    ; 010ac: v_add3_u32 v1, s47, v1, v29
    dd 0xbf880f9f    ; 010b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380100, 0x00030201    ; 010b8: ds_store_2addr_b32 v1, v2, v3 offset1:1
    dd 0xd8380302, 0x00050401    ; 010c0: ds_store_2addr_b32 v1, v4, v5 offset0:2 offset1:3
    dd 0xd8380504, 0x00070601    ; 010c8: ds_store_2addr_b32 v1, v6, v7 offset0:4 offset1:5
    dd 0xd8380706, 0x00090801    ; 010d0: ds_store_2addr_b32 v1, v8, v9 offset0:6 offset1:7
    dd 0xd8381110, 0x000b0a01    ; 010d8: ds_store_2addr_b32 v1, v10, v11 offset0:16 offset1:17
    dd 0xd8381312, 0x000d0c01    ; 010e0: ds_store_2addr_b32 v1, v12, v13 offset0:18 offset1:19
    dd 0xd8381514, 0x000f0e01    ; 010e8: ds_store_2addr_b32 v1, v14, v15 offset0:20 offset1:21
    dd 0xd8381716, 0x00111001    ; 010f0: ds_store_2addr_b32 v1, v16, v17 offset0:22 offset1:23
    dd 0xd8382120, 0x00131201    ; 010f8: ds_store_2addr_b32 v1, v18, v19 offset0:32 offset1:33
    dd 0xd8382322, 0x00151401    ; 01100: ds_store_2addr_b32 v1, v20, v21 offset0:34 offset1:35
    dd 0xd8382524, 0x00171601    ; 01108: ds_store_2addr_b32 v1, v22, v23 offset0:36 offset1:37
    dd 0xd8382726, 0x00191801    ; 01110: ds_store_2addr_b32 v1, v24, v25 offset0:38 offset1:39
    dd 0xbe80007e    ; 01118: s_mov_b32 s0, exec_lo
    dd 0x7d9800ff, 0x00000120    ; 0111c: v_cmpx_gt_u32_e32 0x120, v0
    dd 0xbfa5000e    ; 01124: s_cbranch_execz 14
    dd 0xbf88ff83    ; 01128: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x02000084    ; 0112c: v_dual_mov_b32 v2, 0 :: v_dual_lshlrev_b32 v1, 4, v0
    dd 0x7c9800a0    ; 01134: v_cmp_gt_u32_e32 vcc_lo, 32, v0
    dd 0xbf870002    ; 01138: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca100102, 0x03040102    ; 0113c: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x7e0a0302    ; 01144: v_mov_b32_e32 v5, v2
    dd 0xbf880f9f    ; 01148: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c6200, 0x00000201    ; 0114c: ds_store_b128 v1, v[2:5] offset:25088
    dd 0x8b7e6a7e    ; 01154: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xdb7c7200, 0x00000201    ; 01158: ds_store_b128 v1, v[2:5] offset:29184
    dd 0x8c7e007e    ; 01160: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 01164: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01168: s_barrier_signal -1
    dd 0x8b007e2d    ; 0116c: s_and_b32 s0, s45, exec_lo
    dd 0xbf94ffff    ; 01170: s_barrier_wait 0xffff
    dd 0xbfa10004    ; 01174: s_cbranch_scc0 4
    dd 0x7e000500    ; 01178: v_readfirstlane_b32 s0, v0
    dd 0xbf089f00    ; 0117c: s_cmp_gt_u32 s0, 31
    dd 0xbfa20001    ; 01180: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 01184: s_barrier_signal -3
    dd 0xbf042138    ; 01188: s_cmp_lt_i32 s56, s33
    dd 0xbfa11067    ; 0118c: s_cbranch_scc0 4199
    dd 0x841a8438    ; 01190: s_lshl_b32 s26, s56, 4
    dd 0xbf870499    ; 01194: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81801a60    ; 01198: s_sub_co_i32 s0, s96, s26
    dd 0x89399000    ; 0119c: s_min_i32 s57, s0, 16
    dd 0x8b007e2e    ; 011a0: s_and_b32 s0, s46, exec_lo
    dd 0xbfa11063    ; 011a4: s_cbranch_scc0 4195
    dd 0xbf88ff83    ; 011a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020084    ; 011ac: v_lshrrev_b32_e32 v1, 4, v0
    dd 0x16146483    ; 011b0: v_mul_u32_u24_e32 v10, 3, v50
    dd 0xbf42f266    ; 011b4: s_cmp_eq_f32 s102, 1.0
    dd 0xbf870091    ; 011b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30041482    ; 011bc: v_lshlrev_b32_e32 v2, 2, v10
    dd 0xd60b000b, 0x0409ff01, 0x000000c4    ; 011c0: v_mad_u32_u24 v11, v1, 0xc4, v2
    dd 0xbf870001    ; 011cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0816ff, 0x00000c40    ; 011d0: v_add_nc_u32_e32 v4, 0xc40, v11
    dd 0x4a0c16ff, 0x00001880    ; 011d8: v_add_nc_u32_e32 v6, 0x1880, v11
    dd 0x4a1016ff, 0x000024c0    ; 011e0: v_add_nc_u32_e32 v8, 0x24c0, v11
    dd 0xbf883f9f    ; 011e8: s_wait_alu depctr_va_vdst(3)
    dd 0xd8d80008, 0x1400000b    ; 011ec: ds_load_b32 v20, v11 offset:8
    dd 0xd8d80c48, 0x1500000b    ; 011f4: ds_load_b32 v21, v11 offset:3144
    dd 0xd8d81888, 0x1600000b    ; 011fc: ds_load_b32 v22, v11 offset:6280
    dd 0xd8d824c8, 0x1700000b    ; 01204: ds_load_b32 v23, v11 offset:9416
    dd 0xd8d83108, 0x1800000b    ; 0120c: ds_load_b32 v24, v11 offset:12552
    dd 0xd8d83d48, 0x1900000b    ; 01214: ds_load_b32 v25, v11 offset:15688
    dd 0xd8d84988, 0x1d00000b    ; 0121c: ds_load_b32 v29, v11 offset:18824
    dd 0xd8dc0100, 0x0200000b    ; 01224: ds_load_2addr_b32 v[2:3], v11 offset1:1
    dd 0xd8d855c8, 0x1e00000b    ; 0122c: ds_load_b32 v30, v11 offset:21960
    dd 0xbf882f9f    ; 01234: s_wait_alu depctr_va_vdst(2)
    dd 0xd8dc0100, 0x04000004    ; 01238: ds_load_2addr_b32 v[4:5], v4 offset1:1
    dd 0xbf881f9f    ; 01240: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x06000006    ; 01244: ds_load_2addr_b32 v[6:7], v6 offset1:1
    dd 0xbf880f9f    ; 0124c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0100, 0x08000008    ; 01250: ds_load_2addr_b32 v[8:9], v8 offset1:1
    dd 0x4a1816ff, 0x00003100    ; 01258: v_add_nc_u32_e32 v12, 0x3100, v11
    dd 0x4a1c16ff, 0x00003d40    ; 01260: v_add_nc_u32_e32 v14, 0x3d40, v11
    dd 0x4a2016ff, 0x00004980    ; 01268: v_add_nc_u32_e32 v16, 0x4980, v11
    dd 0xbf88ff8f    ; 01270: s_wait_alu depctr_vm_vsrc(3)
    dd 0x4a1616ff, 0x000055c0    ; 01274: v_add_nc_u32_e32 v11, 0x55c0, v11
    dd 0xbf883f9f    ; 0127c: s_wait_alu depctr_va_vdst(3)
    dd 0xd8dc0100, 0x0c00000c    ; 01280: ds_load_2addr_b32 v[12:13], v12 offset1:1
    dd 0xbf882f9f    ; 01288: s_wait_alu depctr_va_vdst(2)
    dd 0xd8dc0100, 0x0e00000e    ; 0128c: ds_load_2addr_b32 v[14:15], v14 offset1:1
    dd 0xbf881f9f    ; 01294: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x10000010    ; 01298: ds_load_2addr_b32 v[16:17], v16 offset1:1
    dd 0xbf880f9f    ; 012a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0100, 0x1200000b    ; 012a4: ds_load_2addr_b32 v[18:19], v11 offset1:1
    dd 0xbfc6000f    ; 012ac: s_wait_dscnt 0xf
    dd 0xbf88ff83    ; 012b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06162880    ; 012b4: v_add_f32_e32 v11, 0, v20
    dd 0xbfc6000e    ; 012b8: s_wait_dscnt 0xe
    dd 0xbf870131    ; 012bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x06162b0b    ; 012c0: v_add_f32_e32 v11, v11, v21
    dd 0xbfc60008    ; 012c4: s_wait_dscnt 0x8
    dd 0xcc294002, 0x0a010102    ; 012c8: v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    dd 0x06162d0b    ; 012d0: v_add_f32_e32 v11, v11, v22
    dd 0xbfc60006    ; 012d4: s_wait_dscnt 0x6
    dd 0xbf870112    ; 012d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020902    ; 012dc: v_pk_add_f32 v[2:3], v[2:3], v[4:5]
    dd 0x06082f0b    ; 012e4: v_add_f32_e32 v4, v11, v23
    dd 0xbfc60005    ; 012e8: s_wait_dscnt 0x5
    dd 0xbf870112    ; 012ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020d02    ; 012f0: v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    dd 0x06083104    ; 012f8: v_add_f32_e32 v4, v4, v24
    dd 0xbfc60004    ; 012fc: s_wait_dscnt 0x4
    dd 0xbf870112    ; 01300: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021102    ; 01304: v_pk_add_f32 v[2:3], v[2:3], v[8:9]
    dd 0x06083304    ; 0130c: v_add_f32_e32 v4, v4, v25
    dd 0xbfc60003    ; 01310: s_wait_dscnt 0x3
    dd 0xbf870112    ; 01314: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021902    ; 01318: v_pk_add_f32 v[2:3], v[2:3], v[12:13]
    dd 0x06083b04    ; 01320: v_add_f32_e32 v4, v4, v29
    dd 0xbfc60002    ; 01324: s_wait_dscnt 0x2
    dd 0xbf870112    ; 01328: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021d02    ; 0132c: v_pk_add_f32 v[2:3], v[2:3], v[14:15]
    dd 0x060a3d04    ; 01334: v_add_f32_e32 v5, v4, v30
    dd 0xbfc60001    ; 01338: s_wait_dscnt 0x1
    dd 0xbf8700a2    ; 0133c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a022102    ; 01340: v_pk_add_f32 v[2:3], v[2:3], v[16:17]
    dd 0xbfc60000    ; 01348: s_wait_dscnt 0x0
    dd 0xcc294002, 0x1a022502    ; 0134c: v_pk_add_f32 v[2:3], v[2:3], v[18:19]
    dd 0xbfa11da6    ; 01354: s_cbranch_scc0 7590
    dd 0xbf870001    ; 01358: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5080104, 0x0201ff02, 0xbfb8aa3b    ; 0135c: v_mul_f32_e64 v4, |v2|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff02, 0x42ce8ed0    ; 01368: v_cmp_ngt_f32_e64 vcc_lo, |v2|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff02, 0xc2b17218    ; 01374: v_cmp_nlt_f32_e64 s0, |v2|, 0xc2b17218
    dd 0x2c160480    ; 01380: v_max_num_f32_e32 v11, 0, v2
    dd 0xd4110001, 0x020204ff, 0x41a00000    ; 01384: v_cmp_lt_f32_e64 s1, 0x41a00000, v2
    dd 0xd5080108, 0x0201ff05, 0xbfb8aa3b    ; 01390: v_mul_f32_e64 v8, |v5|, 0xbfb8aa3b
    dd 0xd41b0102, 0x0201ff05, 0x42ce8ed0    ; 0139c: v_cmp_ngt_f32_e64 s2, |v5|, 0x42ce8ed0
    dd 0xd41e0103, 0x0201ff05, 0xc2b17218    ; 013a8: v_cmp_nlt_f32_e64 s3, |v5|, 0xc2b17218
    dd 0xd5080109, 0x0201ff03, 0xbfb8aa3b    ; 013b4: v_mul_f32_e64 v9, |v3|, 0xbfb8aa3b
    dd 0xd41b0105, 0x0201ff03, 0x42ce8ed0    ; 013c0: v_cmp_ngt_f32_e64 s5, |v3|, 0x42ce8ed0
    dd 0xd41e0106, 0x0201ff03, 0xc2b17218    ; 013cc: v_cmp_nlt_f32_e64 s6, |v3|, 0xc2b17218
    dd 0xd4110007, 0x020206ff, 0x41a00000    ; 013d8: v_cmp_lt_f32_e64 s7, 0x41a00000, v3
    dd 0xca940a80, 0x07060680    ; 013e4: v_dual_max_num_f32 v7, 0, v5 :: v_dual_max_num_f32 v6, 0, v3
    dd 0xd4110008, 0x02020aff, 0x41a00000    ; 013ec: v_cmp_lt_f32_e64 s8, 0x41a00000, v5
    dd 0xd4440004, 0x02020239    ; 013f8: v_cmp_gt_i32_e64 s4, s57, v1
    dd 0xd4430009, 0x02020239    ; 01400: v_cmp_le_i32_e64 s9, s57, v1
    dd 0x7e184704    ; 01408: v_rndne_f32_e32 v12, v4
    dd 0xd613010d, 0x8411ff02, 0xbfb8aa3b    ; 0140c: v_fma_f32 v13, |v2|, 0xbfb8aa3b, -v4
    dd 0x7e1c4708    ; 01418: v_rndne_f32_e32 v14, v8
    dd 0xd613010f, 0x8421ff05, 0xbfb8aa3b    ; 0141c: v_fma_f32 v15, |v5|, 0xbfb8aa3b, -v8
    dd 0x7e204709    ; 01428: v_rndne_f32_e32 v16, v9
    dd 0xd6130111, 0x8425ff03, 0xbfb8aa3b    ; 0142c: v_fma_f32 v17, |v3|, 0xbfb8aa3b, -v9
    dd 0x08081904    ; 01438: v_sub_f32_e32 v4, v4, v12
    dd 0xd613010d, 0x0435ff02, 0xb2a5705f    ; 0143c: v_fma_f32 v13, |v2|, 0xb2a5705f, v13
    dd 0x7e18110c    ; 01448: v_cvt_i32_f32_e32 v12, v12
    dd 0x08101d08    ; 0144c: v_sub_f32_e32 v8, v8, v14
    dd 0xd613010f, 0x043dff05, 0xb2a5705f    ; 01450: v_fma_f32 v15, |v5|, 0xb2a5705f, v15
    dd 0x7e1c110e    ; 0145c: v_cvt_i32_f32_e32 v14, v14
    dd 0x08122109    ; 01460: v_sub_f32_e32 v9, v9, v16
    dd 0xd6130111, 0x0445ff03, 0xb2a5705f    ; 01464: v_fma_f32 v17, |v3|, 0xb2a5705f, v17
    dd 0x7e201110    ; 01470: v_cvt_i32_f32_e32 v16, v16
    dd 0x061a1b04    ; 01474: v_add_f32_e32 v13, v4, v13
    dd 0x06101f08    ; 01478: v_add_f32_e32 v8, v8, v15
    dd 0xbe8a00ff, 0xbeaaaaab    ; 0147c: s_mov_b32 s10, 0xbeaaaaab
    dd 0x06122309    ; 01484: v_add_f32_e32 v9, v9, v17
    dd 0xbf870113    ; 01488: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e1a4b0d    ; 0148c: v_exp_f32_e32 v13, v13
    dd 0x7e104b08    ; 01490: v_exp_f32_e32 v8, v8
    dd 0xbf870391    ; 01494: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_3)
    dd 0x7e124b09    ; 01498: v_exp_f32_e32 v9, v9
    dd 0xd71c000c, 0x0202190d    ; 0149c: v_ldexp_f32 v12, v13, v12
    dd 0xbf870296    ; 014a4: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd71c0008, 0x02021d08    ; 014a8: v_ldexp_f32 v8, v8, v14
    dd 0xd71c0009, 0x02022109    ; 014b0: v_ldexp_f32 v9, v9, v16
    dd 0xbf870113    ; 014b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02181880    ; 014bc: v_cndmask_b32_e32 v12, 0, v12, vcc_lo
    dd 0xcf249080, 0x02080080, 0x0d050908    ; 014c0: v_dual_cndmask_b32 v8, 0, v8, s2 :: v_dual_cndmask_b32 v13, 0, v9, s5
    dd 0xbf870112    ; 014cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010010, 0x000218ff, 0x7f800000    ; 014d0: v_cndmask_b32_e64 v16, 0x7f800000, v12, s0
    dd 0xd5010009, 0x000e10ff, 0x7f800000    ; 014dc: v_cndmask_b32_e64 v9, 0x7f800000, v8, s3
    dd 0xbf870193    ; 014e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010008, 0x001a1aff, 0x7f800000    ; 014ec: v_cndmask_b32_e64 v8, 0x7f800000, v13, s6
    dd 0xc90620f2, 0x111220ff, 0xbeaaaaab    ; 014f8: v_dual_add_f32 v17, 1.0, v16 :: v_dual_mul_f32 v18, 0xbeaaaaab, v16
    dd 0x7c2820ff, 0x3c23d70a    ; 01504: v_cmp_gt_f32_e32 vcc_lo, 0x3c23d70a, v16
    dd 0xbf870214    ; 0150c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4140000, 0x020212ff, 0x3c23d70a    ; 01510: v_cmp_gt_f32_e64 s0, 0x3c23d70a, v9
    dd 0xcc29400c, 0x0a01e508    ; 0151c: v_pk_add_f32 v[12:13], v[8:9], 1.0 op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a001508    ; 01524: v_pk_mul_f32 v[14:15], v[8:9], s[10:11] op_sel_hi:[1,0]
    dd 0xd4140002, 0x020210ff, 0x3c23d70a    ; 0152c: v_cmp_gt_f32_e64 s2, 0x3c23d70a, v8
    dd 0xd4140003, 0x020222ff, 0x00800000    ; 01538: v_cmp_gt_f32_e64 s3, 0x800000, v17
    dd 0x062424f0    ; 01544: v_add_f32_e32 v18, 0.5, v18
    dd 0xd4140005, 0x020218ff, 0x00800000    ; 01548: v_cmp_gt_f32_e64 s5, 0x800000, v12
    dd 0xd4140006, 0x02021aff, 0x00800000    ; 01554: v_cmp_gt_f32_e64 s6, 0x800000, v13
    dd 0xcc29400e, 0x0a01e10e    ; 01560: v_pk_add_f32 v[14:15], v[14:15], 0.5 op_sel_hi:[1,0]
    dd 0xd5010013, 0x000d4080    ; 01568: v_cndmask_b32_e64 v19, 0, 32, s3
    dd 0xd5010014, 0x000dfe80, 0x41b17218    ; 01570: v_cndmask_b32_e64 v20, 0, 0x41b17218, s3
    dd 0x10242510    ; 0157c: v_mul_f32_e32 v18, v16, v18
    dd 0xd5010015, 0x00154080    ; 01580: v_cndmask_b32_e64 v21, 0, 32, s5
    dd 0xd5010016, 0x0015fe80, 0x41b17218    ; 01588: v_cndmask_b32_e64 v22, 0, 0x41b17218, s5
    dd 0xd5010017, 0x00194080    ; 01594: v_cndmask_b32_e64 v23, 0, 32, s6
    dd 0xd5010018, 0x0019fe80, 0x41b17218    ; 0159c: v_cndmask_b32_e64 v24, 0, 0x41b17218, s6
    dd 0xcc28420e, 0x5a021d08    ; 015a8: v_pk_mul_f32 v[14:15], v[8:9], v[14:15] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd71c0011, 0x02022711    ; 015b0: v_ldexp_f32 v17, v17, v19
    dd 0x082424f2    ; 015b8: v_sub_f32_e32 v18, 1.0, v18
    dd 0xd71c0013, 0x02022b0c    ; 015bc: v_ldexp_f32 v19, v12, v21
    dd 0xd71c0015, 0x02022f0d    ; 015c4: v_ldexp_f32 v21, v13, v23
    dd 0xcc29400c, 0x0a01e50e    ; 015cc: v_pk_add_f32 v[12:13], v[14:15], 1.0 op_sel_hi:[1,0]
    dd 0x7e1c4f11    ; 015d4: v_log_f32_e32 v14, v17
    dd 0x101e2510    ; 015d8: v_mul_f32_e32 v15, v16, v18
    dd 0x7e204f13    ; 015dc: v_log_f32_e32 v16, v19
    dd 0x7e224f15    ; 015e0: v_log_f32_e32 v17, v21
    dd 0xcc284008, 0x1a021908    ; 015e4: v_pk_mul_f32 v[8:9], v[8:9], v[12:13]
    dd 0xbf870327    ; 015ec: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0x10181cff, 0x3f317217    ; 015f0: v_mul_f32_e32 v12, 0x3f317217, v14
    dd 0xd4110103, 0x0201ff0e, 0x7f800000    ; 015f8: v_cmp_lt_f32_e64 s3, |v14|, 0x7f800000
    dd 0x101a20ff, 0x3f317217    ; 01604: v_mul_f32_e32 v13, 0x3f317217, v16
    dd 0xd4110105, 0x0201ff10, 0x7f800000    ; 0160c: v_cmp_lt_f32_e64 s5, |v16|, 0x7f800000
    dd 0xbf870245    ; 01618: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x102422ff, 0x3f317217    ; 0161c: v_mul_f32_e32 v18, 0x3f317217, v17
    dd 0xd4110106, 0x0201ff11, 0x7f800000    ; 01624: v_cmp_lt_f32_e64 s6, |v17|, 0x7f800000
    dd 0xd6130013, 0x8431ff0e, 0x3f317217    ; 01630: v_fma_f32 v19, v14, 0x3f317217, -v12
    dd 0xd6130015, 0x8435ff10, 0x3f317217    ; 0163c: v_fma_f32 v21, v16, 0x3f317217, -v13
    dd 0xd6130017, 0x8449ff11, 0x3f317217    ; 01648: v_fma_f32 v23, v17, 0x3f317217, -v18
    dd 0xbe8a00ff, 0x3377d1cf    ; 01654: s_mov_b32 s10, 0x3377d1cf
    dd 0xbf870482    ; 0165c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf00000a, 0x000e000a, 0x15001013    ; 01660: v_dual_fmac_f32 v19, s10, v14 :: v_dual_fmac_f32 v21, s10, v16
    dd 0xbf870091    ; 0166c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc80822ff, 0x170c270c, 0x3377d1cf    ; 01670: v_dual_fmac_f32 v23, 0x3377d1cf, v17 :: v_dual_add_f32 v12, v12, v19
    dd 0xc9082b0d, 0x0d122f12    ; 0167c: v_dual_add_f32 v13, v13, v21 :: v_dual_add_f32 v18, v18, v23
    dd 0xbf870091    ; 01684: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf24910e, 0x030c0110, 0x0d050d0c    ; 01688: v_dual_cndmask_b32 v12, v14, v12, s3 :: v_dual_cndmask_b32 v13, v16, v13, s5
    dd 0xcf245111, 0x0612010c, 0x0c00140e    ; 01694: v_dual_cndmask_b32 v14, v17, v18, s6 :: v_dual_sub_f32 v12, v12, v20
    dd 0xbf870091    ; 016a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc94a2d0d, 0x0d0e310e    ; 016a4: v_dual_sub_f32 v13, v13, v22 :: v_dual_sub_f32 v14, v14, v24
    dd 0xcf24910c, 0x6a0f010d, 0x0802080c    ; 016ac: v_dual_cndmask_b32 v12, v12, v15, vcc_lo :: v_dual_cndmask_b32 v8, v13, v8, s2
    dd 0xbf870091    ; 016b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf24410e, 0x0009010b, 0x0b000c09    ; 016bc: v_dual_cndmask_b32 v9, v14, v9, s0 :: v_dual_add_f32 v11, v11, v12
    dd 0xcc294006, 0x1a021106    ; 016c8: v_pk_add_f32 v[6:7], v[6:7], v[8:9]
    dd 0xbf870111    ; 016d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf24910b, 0x01020106, 0x03070302    ; 016d4: v_dual_cndmask_b32 v2, v11, v2, s1 :: v_dual_cndmask_b32 v3, v6, v3, s7
    dd 0xd5010005, 0x00220b07    ; 016e0: v_cndmask_b32_e64 v5, v7, v5, s8
    dd 0xbf870222    ; 016e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd4140000, 0x020204ff, 0x0f800000    ; 016ec: v_cmp_gt_f32_e64 s0, 0xf800000, v2
    dd 0x100c04ff, 0x4f800000    ; 016f8: v_mul_f32_e32 v6, 0x4f800000, v2
    dd 0xd4140001, 0x020206ff, 0x0f800000    ; 01700: v_cmp_gt_f32_e64 s1, 0xf800000, v3
    dd 0xbf8700a4    ; 0170c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd4140002, 0x02020aff, 0x0f800000    ; 01710: v_cmp_gt_f32_e64 s2, 0xf800000, v5
    dd 0xc8c60aff, 0x070806ff, 0x4f800000    ; 0171c: v_dual_mul_f32 v7, 0x4f800000, v5 :: v_dual_mul_f32 v8, 0x4f800000, v3
    dd 0xcf249102, 0x00060105, 0x05020702    ; 01728: v_dual_cndmask_b32 v2, v2, v6, s0 :: v_dual_cndmask_b32 v5, v5, v7, s2
    dd 0xbf870112    ; 01734: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010006, 0x00061103    ; 01738: v_cndmask_b32_e64 v6, v3, v8, s1
    dd 0x7e066702    ; 01740: v_sqrt_f32_e32 v3, v2
    dd 0xd47e006a, 0x0201ff02, 0x00000260    ; 01744: v_cmp_class_f32_e64 vcc_lo, v2, 0x260
    dd 0xbf8703c3    ; 01750: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(TRANS32_DEP_3)
    dd 0x7e0e6705    ; 01754: v_sqrt_f32_e32 v7, v5
    dd 0xd47e0003, 0x0201ff05, 0x00000260    ; 01758: v_cmp_class_f32_e64 s3, v5, 0x260
    dd 0x7e106706    ; 01764: v_sqrt_f32_e32 v8, v6
    dd 0xd47e0005, 0x0201ff06, 0x00000260    ; 01768: v_cmp_class_f32_e64 s5, v6, 0x260
    dd 0xcf4100c1, 0x00030081, 0x0b000309    ; 01774: v_dual_add_nc_u32 v9, -1, v3 :: v_dual_add_nc_u32 v11, 1, v3
    dd 0xbf870296    ; 01780: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xcf4100c1, 0x00070081, 0x0d00070c    ; 01784: v_dual_add_nc_u32 v12, -1, v7 :: v_dual_add_nc_u32 v13, 1, v7
    dd 0xcf4100c1, 0x00080081, 0x0f00080e    ; 01790: v_dual_add_nc_u32 v14, -1, v8 :: v_dual_add_nc_u32 v15, 1, v8
    dd 0xbf870193    ; 0179c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4d3109, 0x0203130b, 0x11020310    ; 017a0: v_dual_fma_f32 v16, -v9, v3, v2 :: v_dual_fma_f32 v17, -v11, v3, v2
    dd 0xcf4d310c, 0x0507130d, 0x13050712    ; 017ac: v_dual_fma_f32 v18, -v12, v7, v5 :: v_dual_fma_f32 v19, -v13, v7, v5
    dd 0xbf870193    ; 017b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4d310e, 0x0608130f, 0x15060814    ; 017bc: v_dual_fma_f32 v20, -v14, v8, v6 :: v_dual_fma_f32 v21, -v15, v8, v6
    dd 0xd4160006, 0x02022080    ; 017c8: v_cmp_ge_f32_e64 s6, 0, v16
    dd 0xbf870214    ; 017d0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4110007, 0x02022280    ; 017d4: v_cmp_lt_f32_e64 s7, 0, v17
    dd 0xd4160008, 0x02022480    ; 017dc: v_cmp_ge_f32_e64 s8, 0, v18
    dd 0xd411000a, 0x02022680    ; 017e4: v_cmp_lt_f32_e64 s10, 0, v19
    dd 0xd416000b, 0x02022880    ; 017ec: v_cmp_ge_f32_e64 s11, 0, v20
    dd 0xd411000c, 0x02022a80    ; 017f4: v_cmp_lt_f32_e64 s12, 0, v21
    dd 0xd5010003, 0x001a1303    ; 017fc: v_cndmask_b32_e64 v3, v3, v9, s6
    dd 0xbf870113    ; 01804: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x080c0108, 0x080b0e07    ; 01808: v_dual_cndmask_b32 v7, v7, v12, s8 :: v_dual_cndmask_b32 v8, v8, v14, s11
    dd 0xd5010003, 0x001e1703    ; 01814: v_cndmask_b32_e64 v3, v3, v11, s7
    dd 0xbf870112    ; 0181c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x0a0d0108, 0x080c0f07    ; 01820: v_dual_cndmask_b32 v7, v7, v13, s10 :: v_dual_cndmask_b32 v8, v8, v15, s12
    dd 0x101206ff, 0x37800000    ; 0182c: v_mul_f32_e32 v9, 0x37800000, v3
    dd 0xbf870112    ; 01834: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc8c60eff, 0x0b0c10ff, 0x37800000    ; 01838: v_dual_mul_f32 v11, 0x37800000, v7 :: v_dual_mul_f32 v12, 0x37800000, v8
    dd 0xd5010003, 0x00021303    ; 01844: v_cndmask_b32_e64 v3, v3, v9, s0
    dd 0xbf870092    ; 0184c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249107, 0x020b0108, 0x08010c07    ; 01850: v_dual_cndmask_b32 v7, v7, v11, s2 :: v_dual_cndmask_b32 v8, v8, v12, s1
    dd 0xcf249107, 0x03050108, 0x06050607    ; 0185c: v_dual_cndmask_b32 v7, v7, v5, s3 :: v_dual_cndmask_b32 v6, v8, v6, s5
    dd 0xbe802009    ; 01868: s_and_saveexec_b32 s0, s9
    dd 0xbf870009    ; 0186c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d00007e    ; 01870: s_xor_b32 s0, exec_lo, s0
    dd 0x4a081418    ; 01874: v_add_nc_u32_e32 v4, s24, v10
    dd 0xbe802200    ; 01878: s_or_saveexec_b32 s0, s0
    dd 0x02060503    ; 0187c: v_cndmask_b32_e32 v3, v3, v2, vcc_lo
    dd 0x8d7e007e    ; 01880: s_xor_b32 exec_lo, exec_lo, s0
    dd 0xbfa50015    ; 01884: s_cbranch_execz 21
    dd 0xbf8700b1    ; 01888: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xca100103, 0x0c0c0106    ; 0188c: v_dual_mov_b32 v12, v3 :: v_dual_mov_b32 v13, v6
    dd 0xcf210107, 0x0000001a, 0x0200010e    ; 01894: v_dual_mov_b32 v14, v7 :: v_dual_add_nc_u32 v2, s26, v1
    dd 0xca200080, 0x09041418    ; 018a0: v_dual_mov_b32 v9, 0 :: v_dual_add_nc_u32 v4, s24, v10
    dd 0xd6350008, 0x0411ff02, 0x00000180    ; 018a8: v_mad_u32 v8, v2, 0x180, v4
    dd 0xbf870001    ; 018b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x01590508    ; 018b8: v_lshl_add_u64 v[8:9], v[8:9], 2, s[86:87]
    dd 0xbf880f9f    ; 018c0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 018c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07007c, 0x06080000, 0x00000008    ; 018c8: global_store_b96 v[8:9], v[12:14], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 018d4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 018d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbed50039    ; 018dc: s_mov_b32 s85, s57
    dd 0xbed40038    ; 018e0: s_mov_b32 s84, s56
    dd 0x8c7e007e    ; 018e4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x8b007e2d    ; 018e8: s_and_b32 s0, s45, exec_lo
    dd 0xbfa10001    ; 018ec: s_cbranch_scc0 1
    dd 0xbf94fffd    ; 018f0: s_barrier_wait 0xfffd
    dd 0xbfc00000    ; 018f4: s_wait_loadcnt 0x0
    dd 0xcf11011a, 0x00030081, 0x0e000402    ; 018f8: v_dual_add_f32 v2, v26, v3 :: v_dual_add_nc_u32 v14, 1, v4
    dd 0x4a100882    ; 01904: v_add_nc_u32_e32 v8, 2, v4
    dd 0xcf212080, 0x00000081, 0x09400005    ; 01908: v_dual_mov_b32 v5, 0 :: v_dual_bitop2_b32 v9, 1, v0 bitop3:0x40
    dd 0xbf870003    ; 01914: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e1602fa, 0xff016102    ; 01918: v_mov_b32_dpp v11, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e1e02fa, 0xff016202    ; 01920: v_mov_b32_dpp v15, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff016302    ; 01928: v_mov_b32_dpp v18, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x36180082    ; 01930: v_and_b32_e32 v12, 2, v0
    dd 0x361a0084    ; 01934: v_and_b32_e32 v13, 4, v0
    dd 0x36200088    ; 01938: v_and_b32_e32 v16, 8, v0
    dd 0xd44a0001, 0x02021280    ; 0193c: v_cmp_eq_u32_e64 s1, 0, v9
    dd 0x7c8204c1    ; 01944: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd41d0000, 0x02020480    ; 01948: v_cmp_neq_f32_e64 s0, 0, v2
    dd 0xd44a0002, 0x02021880    ; 01950: v_cmp_eq_u32_e64 s2, 0, v12
    dd 0xd44a0003, 0x02021a80    ; 01958: v_cmp_eq_u32_e64 s3, 0, v13
    dd 0xd44a0005, 0x02022080    ; 01960: v_cmp_eq_u32_e64 s5, 0, v16
    dd 0xd5010009, 0x01a98281    ; 01968: v_cndmask_b32_e64 v9, 1, -1, vcc_lo
    dd 0xca10011b, 0x0c0c011c    ; 01970: v_dual_mov_b32 v12, v27 :: v_dual_mov_b32 v13, v28
    dd 0xbed30080    ; 01978: s_mov_b32 s83, 0
    dd 0xbf870112    ; 0197c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a120509    ; 01980: v_add_nc_u32_e32 v9, v9, v2
    dd 0xcc294010, 0x1a020d0c    ; 01984: v_pk_add_f32 v[16:17], v[12:13], v[6:7]
    dd 0xbf870112    ; 0198c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010009, 0x000212ff, 0x80000001    ; 01990: v_cndmask_b32_e64 v9, 0x80000001, v9, s0
    dd 0x7c280510    ; 0199c: v_cmp_gt_f32_e32 vcc_lo, v16, v2
    dd 0xbf870003    ; 019a0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd4140000, 0x02020511    ; 019a4: v_cmp_gt_f32_e64 s0, v17, v2
    dd 0xd4160006, 0x02022102    ; 019ac: v_cmp_ge_f32_e64 s6, v2, v16
    dd 0xd4140007, 0x02022111    ; 019b4: v_cmp_gt_f32_e64 s7, v17, v16
    dd 0xd4160008, 0x02022302    ; 019bc: v_cmp_ge_f32_e64 s8, v2, v17
    dd 0xd4160009, 0x02022310    ; 019c4: v_cmp_ge_f32_e64 s9, v16, v17
    dd 0xd501000c, 0x01a90280    ; 019cc: v_cndmask_b32_e64 v12, 0, 1, vcc_lo
    dd 0xd501000d, 0x00010280    ; 019d4: v_cndmask_b32_e64 v13, 0, 1, s0
    dd 0xd5010013, 0x00190280    ; 019dc: v_cndmask_b32_e64 v19, 0, 1, s6
    dd 0xd5010014, 0x001d0280    ; 019e4: v_cndmask_b32_e64 v20, 0, 1, s7
    dd 0xd5010015, 0x00210280    ; 019ec: v_cndmask_b32_e64 v21, 0, 1, s8
    dd 0xd5010016, 0x00250280    ; 019f4: v_cndmask_b32_e64 v22, 0, 1, s9
    dd 0xcf249109, 0x01020109, 0x18020217    ; 019fc: v_dual_cndmask_b32 v23, v9, v2, s1 :: v_dual_cndmask_b32 v24, v9, v2, s2
    dd 0xcf249109, 0x03020109, 0x09050219    ; 01a08: v_dual_cndmask_b32 v25, v9, v2, s3 :: v_dual_cndmask_b32 v9, v9, v2, s5
    dd 0xbf870192    ; 01a14: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c221717    ; 01a18: v_cmp_lt_f32_e32 vcc_lo, v23, v11
    dd 0xd4110000, 0x02021f18    ; 01a1c: v_cmp_lt_f32_e64 s0, v24, v15
    dd 0xd4110011, 0x02022518    ; 01a24: v_cmp_lt_f32_e64 s17, v24, v18
    dd 0xd5207c0c, 0x01aa190d    ; 01a2c: v_add_co_ci_u32_e64 v12, null, v13, v12, vcc_lo
    dd 0xbf870253    ; 01a34: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0xd501000d, 0x00010280    ; 01a38: v_cndmask_b32_e64 v13, 0, 1, s0
    dd 0x7e3402fa, 0xff016402    ; 01a40: v_mov_b32_dpp v26, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016502    ; 01a48: v_mov_b32_dpp v27, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016602    ; 01a50: v_mov_b32_dpp v28, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016702    ; 01a58: v_mov_b32_dpp v29, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7c223519    ; 01a60: v_cmp_lt_f32_e32 vcc_lo, v25, v26
    dd 0xbf870214    ; 01a64: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4110009, 0x02023719    ; 01a68: v_cmp_lt_f32_e64 s9, v25, v27
    dd 0xd4110006, 0x02023919    ; 01a70: v_cmp_lt_f32_e64 s6, v25, v28
    dd 0xbf8701a4    ; 01a78: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd4110000, 0x02023b19    ; 01a7c: v_cmp_lt_f32_e64 s0, v25, v29
    dd 0xd501001e, 0x01a90280    ; 01a84: v_cndmask_b32_e64 v30, 0, 1, vcc_lo
    dd 0xd501001f, 0x00190280    ; 01a8c: v_cndmask_b32_e64 v31, 0, 1, s6
    dd 0x7e4002fa, 0xff016802    ; 01a94: v_mov_b32_dpp v32, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff016902    ; 01a9c: v_mov_b32_dpp v33, v2 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff016a02    ; 01aa4: v_mov_b32_dpp v34, v2 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff016b02    ; 01aac: v_mov_b32_dpp v35, v2 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0xbf870214    ; 01ab4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4110007, 0x02024109    ; 01ab8: v_cmp_lt_f32_e64 s7, v9, v32
    dd 0xd4110006, 0x02024309    ; 01ac0: v_cmp_lt_f32_e64 s6, v9, v33
    dd 0xbf870214    ; 01ac8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4110008, 0x02024509    ; 01acc: v_cmp_lt_f32_e64 s8, v9, v34
    dd 0x7c224709    ; 01ad4: v_cmp_lt_f32_e32 vcc_lo, v9, v35
    dd 0xbf870194    ; 01ad8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010024, 0x001d0280    ; 01adc: v_cndmask_b32_e64 v36, 0, 1, s7
    dd 0xd5010025, 0x00210280    ; 01ae4: v_cndmask_b32_e64 v37, 0, 1, s8
    dd 0x7e4c02fa, 0xff016c02    ; 01aec: v_mov_b32_dpp v38, v2 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff016d02    ; 01af4: v_mov_b32_dpp v39, v2 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016e02    ; 01afc: v_mov_b32_dpp v40, v2 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016f02    ; 01b04: v_mov_b32_dpp v41, v2 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016110    ; 01b0c: v_mov_b32_dpp v42, v16 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016111    ; 01b14: v_mov_b32_dpp v43, v17 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016210    ; 01b1c: v_mov_b32_dpp v44, v16 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016211    ; 01b24: v_mov_b32_dpp v45, v17 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e5c02fa, 0xff016310    ; 01b2c: v_mov_b32_dpp v46, v16 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff016311    ; 01b34: v_mov_b32_dpp v47, v17 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e6002fa, 0xff016410    ; 01b3c: v_mov_b32_dpp v48, v16 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e6202fa, 0xff016411    ; 01b44: v_mov_b32_dpp v49, v17 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e6602fa, 0xff016510    ; 01b4c: v_mov_b32_dpp v51, v16 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e6802fa, 0xff016511    ; 01b54: v_mov_b32_dpp v52, v17 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e6a02fa, 0xff016610    ; 01b5c: v_mov_b32_dpp v53, v16 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e6c02fa, 0xff016611    ; 01b64: v_mov_b32_dpp v54, v17 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e6e02fa, 0xff016710    ; 01b6c: v_mov_b32_dpp v55, v16 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e7002fa, 0xff016711    ; 01b74: v_mov_b32_dpp v56, v17 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016810    ; 01b7c: v_mov_b32_dpp v57, v16 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7402fa, 0xff016811    ; 01b84: v_mov_b32_dpp v58, v17 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016910    ; 01b8c: v_mov_b32_dpp v59, v16 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016911    ; 01b94: v_mov_b32_dpp v60, v17 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e7a02fa, 0xff016a10    ; 01b9c: v_mov_b32_dpp v61, v16 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e7c02fa, 0xff016a11    ; 01ba4: v_mov_b32_dpp v62, v17 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e7e02fa, 0xff016b10    ; 01bac: v_mov_b32_dpp v63, v16 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e8002fa, 0xff016b11    ; 01bb4: v_mov_b32_dpp v64, v17 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e8202fa, 0xff016c10    ; 01bbc: v_mov_b32_dpp v65, v16 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e8402fa, 0xff016c11    ; 01bc4: v_mov_b32_dpp v66, v17 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e8602fa, 0xff016d10    ; 01bcc: v_mov_b32_dpp v67, v16 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e8802fa, 0xff016d11    ; 01bd4: v_mov_b32_dpp v68, v17 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e8a02fa, 0xff016e10    ; 01bdc: v_mov_b32_dpp v69, v16 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e8c02fa, 0xff016e11    ; 01be4: v_mov_b32_dpp v70, v17 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e8e02fa, 0xff016f10    ; 01bec: v_mov_b32_dpp v71, v16 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e9002fa, 0xff016f11    ; 01bf4: v_mov_b32_dpp v72, v17 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0xd441000a, 0x020220c1    ; 01bfc: v_cmp_lt_i32_e64 s10, -1, v16
    dd 0xd441000b, 0x020222c1    ; 01c04: v_cmp_lt_i32_e64 s11, -1, v17
    dd 0xd41d0012, 0x02022280    ; 01c0c: v_cmp_neq_f32_e64 s18, 0, v17
    dd 0xd41d0013, 0x02022080    ; 01c14: v_cmp_neq_f32_e64 s19, 0, v16
    dd 0xd4110014, 0x02024d09    ; 01c1c: v_cmp_lt_f32_e64 s20, v9, v38
    dd 0xd4110008, 0x02024f09    ; 01c24: v_cmp_lt_f32_e64 s8, v9, v39
    dd 0xd4110015, 0x02025109    ; 01c2c: v_cmp_lt_f32_e64 s21, v9, v40
    dd 0xd4110007, 0x02025309    ; 01c34: v_cmp_lt_f32_e64 s7, v9, v41
    dd 0xd5010049, 0x002d8281    ; 01c3c: v_cndmask_b32_e64 v73, 1, -1, s11
    dd 0xd501004a, 0x00298281    ; 01c44: v_cndmask_b32_e64 v74, 1, -1, s10
    dd 0xd4110016, 0x02025517    ; 01c4c: v_cmp_lt_f32_e64 s22, v23, v42
    dd 0xd4110017, 0x02025717    ; 01c54: v_cmp_lt_f32_e64 s23, v23, v43
    dd 0xd4110018, 0x02025918    ; 01c5c: v_cmp_lt_f32_e64 s24, v24, v44
    dd 0xd4110019, 0x02025b18    ; 01c64: v_cmp_lt_f32_e64 s25, v24, v45
    dd 0xd411001a, 0x02025d18    ; 01c6c: v_cmp_lt_f32_e64 s26, v24, v46
    dd 0xd411001b, 0x02025f18    ; 01c74: v_cmp_lt_f32_e64 s27, v24, v47
    dd 0xd411001c, 0x02026119    ; 01c7c: v_cmp_lt_f32_e64 s28, v25, v48
    dd 0xd411001d, 0x02026319    ; 01c84: v_cmp_lt_f32_e64 s29, v25, v49
    dd 0xd411001e, 0x02026719    ; 01c8c: v_cmp_lt_f32_e64 s30, v25, v51
    dd 0xd411001f, 0x02026919    ; 01c94: v_cmp_lt_f32_e64 s31, v25, v52
    dd 0xd4110021, 0x02026b19    ; 01c9c: v_cmp_lt_f32_e64 s33, v25, v53
    dd 0xd4110022, 0x02026d19    ; 01ca4: v_cmp_lt_f32_e64 s34, v25, v54
    dd 0xd4110023, 0x02026f19    ; 01cac: v_cmp_lt_f32_e64 s35, v25, v55
    dd 0xd4110024, 0x02027119    ; 01cb4: v_cmp_lt_f32_e64 s36, v25, v56
    dd 0xd4110025, 0x02027309    ; 01cbc: v_cmp_lt_f32_e64 s37, v9, v57
    dd 0xd4110026, 0x02027509    ; 01cc4: v_cmp_lt_f32_e64 s38, v9, v58
    dd 0xd4110027, 0x02027709    ; 01ccc: v_cmp_lt_f32_e64 s39, v9, v59
    dd 0xd4110010, 0x02027909    ; 01cd4: v_cmp_lt_f32_e64 s16, v9, v60
    dd 0xd411000f, 0x02027b09    ; 01cdc: v_cmp_lt_f32_e64 s15, v9, v61
    dd 0xd4110028, 0x02027d09    ; 01ce4: v_cmp_lt_f32_e64 s40, v9, v62
    dd 0xd4110029, 0x02027f09    ; 01cec: v_cmp_lt_f32_e64 s41, v9, v63
    dd 0xd411000e, 0x02028109    ; 01cf4: v_cmp_lt_f32_e64 s14, v9, v64
    dd 0xd411000d, 0x02028309    ; 01cfc: v_cmp_lt_f32_e64 s13, v9, v65
    dd 0xd411002a, 0x02028509    ; 01d04: v_cmp_lt_f32_e64 s42, v9, v66
    dd 0xd411002b, 0x02028709    ; 01d0c: v_cmp_lt_f32_e64 s43, v9, v67
    dd 0xd411000c, 0x02028909    ; 01d14: v_cmp_lt_f32_e64 s12, v9, v68
    dd 0xd411000b, 0x02028b09    ; 01d1c: v_cmp_lt_f32_e64 s11, v9, v69
    dd 0xd411002c, 0x02028d09    ; 01d24: v_cmp_lt_f32_e64 s44, v9, v70
    dd 0xd411002d, 0x02028f09    ; 01d2c: v_cmp_lt_f32_e64 s45, v9, v71
    dd 0xd411000a, 0x02029109    ; 01d34: v_cmp_lt_f32_e64 s10, v9, v72
    dd 0xd5010009, 0x00510280    ; 01d3c: v_cndmask_b32_e64 v9, 0, 1, s20
    dd 0xd5010017, 0x00550280    ; 01d44: v_cndmask_b32_e64 v23, 0, 1, s21
    dd 0xcf41014a, 0x00100149, 0x19001118    ; 01d4c: v_dual_add_nc_u32 v24, v74, v16 :: v_dual_add_nc_u32 v25, v73, v17
    dd 0xd5010049, 0x00590280    ; 01d58: v_cndmask_b32_e64 v73, 0, 1, s22
    dd 0xd501004a, 0x00650280    ; 01d60: v_cndmask_b32_e64 v74, 0, 1, s25
    dd 0xd501004b, 0x00690280    ; 01d68: v_cndmask_b32_e64 v75, 0, 1, s26
    dd 0xd501004c, 0x00750280    ; 01d70: v_cndmask_b32_e64 v76, 0, 1, s29
    dd 0xd501004d, 0x00790280    ; 01d78: v_cndmask_b32_e64 v77, 0, 1, s30
    dd 0xd501004e, 0x00890280    ; 01d80: v_cndmask_b32_e64 v78, 0, 1, s34
    dd 0xd501004f, 0x008d0280    ; 01d88: v_cndmask_b32_e64 v79, 0, 1, s35
    dd 0xd5010050, 0x00990280    ; 01d90: v_cndmask_b32_e64 v80, 0, 1, s38
    dd 0xd5010051, 0x009d0280    ; 01d98: v_cndmask_b32_e64 v81, 0, 1, s39
    dd 0xd5010052, 0x00a10280    ; 01da0: v_cndmask_b32_e64 v82, 0, 1, s40
    dd 0xd5010053, 0x00a50280    ; 01da8: v_cndmask_b32_e64 v83, 0, 1, s41
    dd 0xd5010054, 0x00a90280    ; 01db0: v_cndmask_b32_e64 v84, 0, 1, s42
    dd 0xd5010055, 0x00ad0280    ; 01db8: v_cndmask_b32_e64 v85, 0, 1, s43
    dd 0xd5010056, 0x00b10280    ; 01dc0: v_cndmask_b32_e64 v86, 0, 1, s44
    dd 0xd5010057, 0x00b50280    ; 01dc8: v_cndmask_b32_e64 v87, 0, 1, s45
    dd 0xd5010019, 0x004a32ff, 0x80000001    ; 01dd0: v_cndmask_b32_e64 v25, 0x80000001, v25, s18
    dd 0xd5010018, 0x004e30ff, 0x80000001    ; 01ddc: v_cndmask_b32_e64 v24, 0x80000001, v24, s19
    dd 0xd5207c0c, 0x005e930c    ; 01de8: v_add_co_ci_u32_e64 v12, null, v12, v73, s23
    dd 0xbf870002    ; 01df0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249119, 0x01110118, 0x58011049    ; 01df4: v_dual_cndmask_b32 v73, v25, v17, s1 :: v_dual_cndmask_b32 v88, v24, v16, s1
    dd 0xcf249118, 0x02100118, 0x5a031059    ; 01e00: v_dual_cndmask_b32 v89, v24, v16, s2 :: v_dual_cndmask_b32 v90, v24, v16, s3
    dd 0xcf249119, 0x02110119, 0x5c03115b    ; 01e0c: v_dual_cndmask_b32 v91, v25, v17, s2 :: v_dual_cndmask_b32 v92, v25, v17, s3
    dd 0xcf249119, 0x05110118, 0x18051019    ; 01e18: v_dual_cndmask_b32 v25, v25, v17, s5 :: v_dual_cndmask_b32 v24, v24, v16, s5
    dd 0xd5207c0c, 0x00621b0c    ; 01e24: v_add_co_ci_u32_e64 v12, null, v12, v13, s24
    dd 0xd4110012, 0x02021758    ; 01e2c: v_cmp_lt_f32_e64 s18, v88, v11
    dd 0xd4110013, 0x02021749    ; 01e34: v_cmp_lt_f32_e64 s19, v73, v11
    dd 0xd4110014, 0x02025558    ; 01e3c: v_cmp_lt_f32_e64 s20, v88, v42
    dd 0xd4110015, 0x02025549    ; 01e44: v_cmp_lt_f32_e64 s21, v73, v42
    dd 0xd4110016, 0x02025758    ; 01e4c: v_cmp_lt_f32_e64 s22, v88, v43
    dd 0xd4110017, 0x02025749    ; 01e54: v_cmp_lt_f32_e64 s23, v73, v43
    dd 0xd4110018, 0x02021f59    ; 01e5c: v_cmp_lt_f32_e64 s24, v89, v15
    dd 0xd4110019, 0x02021f5b    ; 01e64: v_cmp_lt_f32_e64 s25, v91, v15
    dd 0xd411001a, 0x02025959    ; 01e6c: v_cmp_lt_f32_e64 s26, v89, v44
    dd 0xd411001d, 0x0202595b    ; 01e74: v_cmp_lt_f32_e64 s29, v91, v44
    dd 0xd411001e, 0x02025b59    ; 01e7c: v_cmp_lt_f32_e64 s30, v89, v45
    dd 0xd4110022, 0x02025b5b    ; 01e84: v_cmp_lt_f32_e64 s34, v91, v45
    dd 0xd5207c0b, 0x0046950c    ; 01e8c: v_add_co_ci_u32_e64 v11, null, v12, v74, s17
    dd 0xd4110011, 0x02022559    ; 01e94: v_cmp_lt_f32_e64 s17, v89, v18
    dd 0xd4110023, 0x0202255b    ; 01e9c: v_cmp_lt_f32_e64 s35, v91, v18
    dd 0xd4110026, 0x02025d59    ; 01ea4: v_cmp_lt_f32_e64 s38, v89, v46
    dd 0xd4110027, 0x02025d5b    ; 01eac: v_cmp_lt_f32_e64 s39, v91, v46
    dd 0xd4110028, 0x02025f59    ; 01eb4: v_cmp_lt_f32_e64 s40, v89, v47
    dd 0xd4110029, 0x02025f5b    ; 01ebc: v_cmp_lt_f32_e64 s41, v91, v47
    dd 0xd411002a, 0x0202355a    ; 01ec4: v_cmp_lt_f32_e64 s42, v90, v26
    dd 0xd411002b, 0x0202355c    ; 01ecc: v_cmp_lt_f32_e64 s43, v92, v26
    dd 0xd411002c, 0x0202615a    ; 01ed4: v_cmp_lt_f32_e64 s44, v90, v48
    dd 0xd411002d, 0x0202615c    ; 01edc: v_cmp_lt_f32_e64 s45, v92, v48
    dd 0xd411002e, 0x0202635a    ; 01ee4: v_cmp_lt_f32_e64 s46, v90, v49
    dd 0xd411002f, 0x0202635c    ; 01eec: v_cmp_lt_f32_e64 s47, v92, v49
    dd 0xd4110030, 0x0202375a    ; 01ef4: v_cmp_lt_f32_e64 s48, v90, v27
    dd 0xd4110031, 0x0202375c    ; 01efc: v_cmp_lt_f32_e64 s49, v92, v27
    dd 0xd4110032, 0x0202675a    ; 01f04: v_cmp_lt_f32_e64 s50, v90, v51
    dd 0xd4110033, 0x0202675c    ; 01f0c: v_cmp_lt_f32_e64 s51, v92, v51
    dd 0xd4110034, 0x0202695a    ; 01f14: v_cmp_lt_f32_e64 s52, v90, v52
    dd 0xd4110035, 0x0202695c    ; 01f1c: v_cmp_lt_f32_e64 s53, v92, v52
    dd 0xd4110036, 0x0202395a    ; 01f24: v_cmp_lt_f32_e64 s54, v90, v28
    dd 0xd4110037, 0x0202395c    ; 01f2c: v_cmp_lt_f32_e64 s55, v92, v28
    dd 0xd4110038, 0x02026b5a    ; 01f34: v_cmp_lt_f32_e64 s56, v90, v53
    dd 0xd4110039, 0x02026b5c    ; 01f3c: v_cmp_lt_f32_e64 s57, v92, v53
    dd 0xd411003a, 0x02026d5a    ; 01f44: v_cmp_lt_f32_e64 s58, v90, v54
    dd 0xd411003b, 0x02026d5c    ; 01f4c: v_cmp_lt_f32_e64 s59, v92, v54
    dd 0xd411003c, 0x02023b5a    ; 01f54: v_cmp_lt_f32_e64 s60, v90, v29
    dd 0xd411003d, 0x02023b5c    ; 01f5c: v_cmp_lt_f32_e64 s61, v92, v29
    dd 0xd411003e, 0x02026f5a    ; 01f64: v_cmp_lt_f32_e64 s62, v90, v55
    dd 0xd411003f, 0x02026f5c    ; 01f6c: v_cmp_lt_f32_e64 s63, v92, v55
    dd 0xd4110040, 0x0202715a    ; 01f74: v_cmp_lt_f32_e64 s64, v90, v56
    dd 0xd4110041, 0x0202715c    ; 01f7c: v_cmp_lt_f32_e64 s65, v92, v56
    dd 0xd4110042, 0x02024118    ; 01f84: v_cmp_lt_f32_e64 s66, v24, v32
    dd 0xd4110043, 0x02024119    ; 01f8c: v_cmp_lt_f32_e64 s67, v25, v32
    dd 0xd4110044, 0x02027318    ; 01f94: v_cmp_lt_f32_e64 s68, v24, v57
    dd 0xd4110045, 0x02027319    ; 01f9c: v_cmp_lt_f32_e64 s69, v25, v57
    dd 0xd4110046, 0x02027518    ; 01fa4: v_cmp_lt_f32_e64 s70, v24, v58
    dd 0xd4110047, 0x02027519    ; 01fac: v_cmp_lt_f32_e64 s71, v25, v58
    dd 0xd4110048, 0x02024318    ; 01fb4: v_cmp_lt_f32_e64 s72, v24, v33
    dd 0xd4110049, 0x02024319    ; 01fbc: v_cmp_lt_f32_e64 s73, v25, v33
    dd 0xd411004a, 0x02027718    ; 01fc4: v_cmp_lt_f32_e64 s74, v24, v59
    dd 0xd411004b, 0x02027719    ; 01fcc: v_cmp_lt_f32_e64 s75, v25, v59
    dd 0xd411004c, 0x02027918    ; 01fd4: v_cmp_lt_f32_e64 s76, v24, v60
    dd 0xd411004d, 0x02027919    ; 01fdc: v_cmp_lt_f32_e64 s77, v25, v60
    dd 0xd411004e, 0x02024518    ; 01fe4: v_cmp_lt_f32_e64 s78, v24, v34
    dd 0xd411004f, 0x02024519    ; 01fec: v_cmp_lt_f32_e64 s79, v25, v34
    dd 0xd4110050, 0x02027b18    ; 01ff4: v_cmp_lt_f32_e64 s80, v24, v61
    dd 0xd4110051, 0x02027b19    ; 01ffc: v_cmp_lt_f32_e64 s81, v25, v61
    dd 0xd4110052, 0x02027d18    ; 02004: v_cmp_lt_f32_e64 s82, v24, v62
    dd 0xd5207c0c, 0x004a2714    ; 0200c: v_add_co_ci_u32_e64 v12, null, v20, v19, s18
    dd 0xd4110012, 0x02027d19    ; 02014: v_cmp_lt_f32_e64 s18, v25, v62
    dd 0xd5207c0d, 0x004e2d15    ; 0201c: v_add_co_ci_u32_e64 v13, null, v21, v22, s19
    dd 0xd4110013, 0x02024718    ; 02024: v_cmp_lt_f32_e64 s19, v24, v35
    dd 0xd501000f, 0x00510280    ; 0202c: v_cndmask_b32_e64 v15, 0, 1, s20
    dd 0xd4110014, 0x02024719    ; 02034: v_cmp_lt_f32_e64 s20, v25, v35
    dd 0xd5010012, 0x00550280    ; 0203c: v_cndmask_b32_e64 v18, 0, 1, s21
    dd 0xd4110015, 0x02027f18    ; 02044: v_cmp_lt_f32_e64 s21, v24, v63
    dd 0xd5010013, 0x00610280    ; 0204c: v_cndmask_b32_e64 v19, 0, 1, s24
    dd 0xd4110018, 0x02027f19    ; 02054: v_cmp_lt_f32_e64 s24, v25, v63
    dd 0xd5207c0c, 0x005a1f0c    ; 0205c: v_add_co_ci_u32_e64 v12, null, v12, v15, s22
    dd 0xd4110016, 0x02028118    ; 02064: v_cmp_lt_f32_e64 s22, v24, v64
    dd 0xd5207c0d, 0x005e250d    ; 0206c: v_add_co_ci_u32_e64 v13, null, v13, v18, s23
    dd 0xd4110017, 0x02028119    ; 02074: v_cmp_lt_f32_e64 s23, v25, v64
    dd 0xd501000f, 0x00650280    ; 0207c: v_cndmask_b32_e64 v15, 0, 1, s25
    dd 0xd4110019, 0x02024d18    ; 02084: v_cmp_lt_f32_e64 s25, v24, v38
    dd 0xd5207c0c, 0x006a270c    ; 0208c: v_add_co_ci_u32_e64 v12, null, v12, v19, s26
    dd 0xd411001a, 0x02024d19    ; 02094: v_cmp_lt_f32_e64 s26, v25, v38
    dd 0xbf870004    ; 0209c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd5207c0d, 0x00761f0d    ; 020a0: v_add_co_ci_u32_e64 v13, null, v13, v15, s29
    dd 0xd411001d, 0x02028318    ; 020a8: v_cmp_lt_f32_e64 s29, v24, v65
    dd 0xd501000f, 0x00790280    ; 020b0: v_cndmask_b32_e64 v15, 0, 1, s30
    dd 0xd411001e, 0x02028319    ; 020b8: v_cmp_lt_f32_e64 s30, v25, v65
    dd 0xd5010012, 0x00890280    ; 020c0: v_cndmask_b32_e64 v18, 0, 1, s34
    dd 0xd4110022, 0x02028518    ; 020c8: v_cmp_lt_f32_e64 s34, v24, v66
    dd 0xd5010013, 0x00990280    ; 020d0: v_cndmask_b32_e64 v19, 0, 1, s38
    dd 0xd4110026, 0x02028519    ; 020d8: v_cmp_lt_f32_e64 s38, v25, v66
    dd 0xd5207c0c, 0x00461f0c    ; 020e0: v_add_co_ci_u32_e64 v12, null, v12, v15, s17
    dd 0xd4110011, 0x02024f18    ; 020e8: v_cmp_lt_f32_e64 s17, v24, v39
    dd 0xd5207c0d, 0x008e250d    ; 020f0: v_add_co_ci_u32_e64 v13, null, v13, v18, s35
    dd 0xd4110023, 0x02024f19    ; 020f8: v_cmp_lt_f32_e64 s35, v25, v39
    dd 0xd501000f, 0x009d0280    ; 02100: v_cndmask_b32_e64 v15, 0, 1, s39
    dd 0xd4110027, 0x02028718    ; 02108: v_cmp_lt_f32_e64 s39, v24, v67
    dd 0xd5207c0b, 0x006e970b    ; 02110: v_add_co_ci_u32_e64 v11, null, v11, v75, s27
    dd 0xd411001b, 0x02028719    ; 02118: v_cmp_lt_f32_e64 s27, v25, v67
    dd 0xd5207c0c, 0x00a2270c    ; 02120: v_add_co_ci_u32_e64 v12, null, v12, v19, s40
    dd 0xd4110028, 0x02028918    ; 02128: v_cmp_lt_f32_e64 s40, v24, v68
    dd 0xd5207c0d, 0x00a61f0d    ; 02130: v_add_co_ci_u32_e64 v13, null, v13, v15, s41
    dd 0xd4110029, 0x02028919    ; 02138: v_cmp_lt_f32_e64 s41, v25, v68
    dd 0xd501000f, 0x00a90280    ; 02140: v_cndmask_b32_e64 v15, 0, 1, s42
    dd 0xd411002a, 0x02025118    ; 02148: v_cmp_lt_f32_e64 s42, v24, v40
    dd 0xd5010012, 0x00ad0280    ; 02150: v_cndmask_b32_e64 v18, 0, 1, s43
    dd 0xd411002b, 0x02025119    ; 02158: v_cmp_lt_f32_e64 s43, v25, v40
    dd 0xd5207c0b, 0x00723d0b    ; 02160: v_add_co_ci_u32_e64 v11, null, v11, v30, s28
    dd 0xd411001c, 0x02028b18    ; 02168: v_cmp_lt_f32_e64 s28, v24, v69
    dd 0xd5207c0c, 0x00b21f0c    ; 02170: v_add_co_ci_u32_e64 v12, null, v12, v15, s44
    dd 0xd411002c, 0x02028b19    ; 02178: v_cmp_lt_f32_e64 s44, v25, v69
    dd 0xd5207c0d, 0x00b6250d    ; 02180: v_add_co_ci_u32_e64 v13, null, v13, v18, s45
    dd 0xd411002d, 0x02028d18    ; 02188: v_cmp_lt_f32_e64 s45, v24, v70
    dd 0xd501000f, 0x00b90280    ; 02190: v_cndmask_b32_e64 v15, 0, 1, s46
    dd 0xd411002e, 0x02028d19    ; 02198: v_cmp_lt_f32_e64 s46, v25, v70
    dd 0xd5010012, 0x00bd0280    ; 021a0: v_cndmask_b32_e64 v18, 0, 1, s47
    dd 0xd411002f, 0x02025318    ; 021a8: v_cmp_lt_f32_e64 s47, v24, v41
    dd 0xd5207c0b, 0x0026990b    ; 021b0: v_add_co_ci_u32_e64 v11, null, v11, v76, s9
    dd 0xd4110009, 0x02025319    ; 021b8: v_cmp_lt_f32_e64 s9, v25, v41
    dd 0xd5207c0c, 0x00c21f0c    ; 021c0: v_add_co_ci_u32_e64 v12, null, v12, v15, s48
    dd 0xd4110030, 0x02028f18    ; 021c8: v_cmp_lt_f32_e64 s48, v24, v71
    dd 0xd5207c0d, 0x00c6250d    ; 021d0: v_add_co_ci_u32_e64 v13, null, v13, v18, s49
    dd 0xd4110031, 0x02028f19    ; 021d8: v_cmp_lt_f32_e64 s49, v25, v71
    dd 0xd501000f, 0x00c90280    ; 021e0: v_cndmask_b32_e64 v15, 0, 1, s50
    dd 0xd4110032, 0x02029119    ; 021e8: v_cmp_lt_f32_e64 s50, v25, v72
    dd 0xd5010012, 0x00cd0280    ; 021f0: v_cndmask_b32_e64 v18, 0, 1, s51
    dd 0xd4110033, 0x02029118    ; 021f8: v_cmp_lt_f32_e64 s51, v24, v72
    dd 0xd5010013, 0x00d90280    ; 02200: v_cndmask_b32_e64 v19, 0, 1, s54
    dd 0xd5010014, 0x00dd0280    ; 02208: v_cndmask_b32_e64 v20, 0, 1, s55
    dd 0xd5010015, 0x00e90280    ; 02210: v_cndmask_b32_e64 v21, 0, 1, s58
    dd 0xd5010016, 0x00ed0280    ; 02218: v_cndmask_b32_e64 v22, 0, 1, s59
    dd 0xd5010018, 0x00f90280    ; 02220: v_cndmask_b32_e64 v24, 0, 1, s62
    dd 0xd5010019, 0x00fd0280    ; 02228: v_cndmask_b32_e64 v25, 0, 1, s63
    dd 0xd501001a, 0x01090280    ; 02230: v_cndmask_b32_e64 v26, 0, 1, s66
    dd 0xd501001b, 0x010d0280    ; 02238: v_cndmask_b32_e64 v27, 0, 1, s67
    dd 0xd501001c, 0x01190280    ; 02240: v_cndmask_b32_e64 v28, 0, 1, s70
    dd 0xd501001d, 0x011d0280    ; 02248: v_cndmask_b32_e64 v29, 0, 1, s71
    dd 0xd501001e, 0x01290280    ; 02250: v_cndmask_b32_e64 v30, 0, 1, s74
    dd 0xd5010020, 0x012d0280    ; 02258: v_cndmask_b32_e64 v32, 0, 1, s75
    dd 0xd5010021, 0x01390280    ; 02260: v_cndmask_b32_e64 v33, 0, 1, s78
    dd 0xd5010022, 0x013d0280    ; 02268: v_cndmask_b32_e64 v34, 0, 1, s79
    dd 0xd5010023, 0x01490280    ; 02270: v_cndmask_b32_e64 v35, 0, 1, s82
    dd 0xd5010026, 0x00490280    ; 02278: v_cndmask_b32_e64 v38, 0, 1, s18
    dd 0xd5010027, 0x00550280    ; 02280: v_cndmask_b32_e64 v39, 0, 1, s21
    dd 0xd5010028, 0x00610280    ; 02288: v_cndmask_b32_e64 v40, 0, 1, s24
    dd 0xd5010029, 0x00650280    ; 02290: v_cndmask_b32_e64 v41, 0, 1, s25
    dd 0xd501002a, 0x00690280    ; 02298: v_cndmask_b32_e64 v42, 0, 1, s26
    dd 0xd501002b, 0x00890280    ; 022a0: v_cndmask_b32_e64 v43, 0, 1, s34
    dd 0xd501002c, 0x00990280    ; 022a8: v_cndmask_b32_e64 v44, 0, 1, s38
    dd 0xd501002d, 0x009d0280    ; 022b0: v_cndmask_b32_e64 v45, 0, 1, s39
    dd 0xd501002e, 0x006d0280    ; 022b8: v_cndmask_b32_e64 v46, 0, 1, s27
    dd 0xd501002f, 0x00a90280    ; 022c0: v_cndmask_b32_e64 v47, 0, 1, s42
    dd 0xd5010030, 0x00ad0280    ; 022c8: v_cndmask_b32_e64 v48, 0, 1, s43
    dd 0xd5010031, 0x00b50280    ; 022d0: v_cndmask_b32_e64 v49, 0, 1, s45
    dd 0xd5010033, 0x00b90280    ; 022d8: v_cndmask_b32_e64 v51, 0, 1, s46
    dd 0xd5010034, 0x00c10280    ; 022e0: v_cndmask_b32_e64 v52, 0, 1, s48
    dd 0xd5010035, 0x00c50280    ; 022e8: v_cndmask_b32_e64 v53, 0, 1, s49
    dd 0xd5207c0b, 0x007e9b0b    ; 022f0: v_add_co_ci_u32_e64 v11, null, v11, v77, s31
    dd 0xd5207c0c, 0x00d21f0c    ; 022f8: v_add_co_ci_u32_e64 v12, null, v12, v15, s52
    dd 0xd5207c0d, 0x00d6250d    ; 02300: v_add_co_ci_u32_e64 v13, null, v13, v18, s53
    dd 0xbf870193    ; 02308: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0b, 0x00863f0b    ; 0230c: v_add_co_ci_u32_e64 v11, null, v11, v31, s33
    dd 0xd5207c0c, 0x00e2270c    ; 02314: v_add_co_ci_u32_e64 v12, null, v12, v19, s56
    dd 0xbf870193    ; 0231c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x00e6290d    ; 02320: v_add_co_ci_u32_e64 v13, null, v13, v20, s57
    dd 0xd5207c0b, 0x00029d0b    ; 02328: v_add_co_ci_u32_e64 v11, null, v11, v78, s0
    dd 0xbf870193    ; 02330: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x00f22b0c    ; 02334: v_add_co_ci_u32_e64 v12, null, v12, v21, s60
    dd 0xd5207c0d, 0x00f62d0d    ; 0233c: v_add_co_ci_u32_e64 v13, null, v13, v22, s61
    dd 0xbf870193    ; 02344: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0b, 0x00929f0b    ; 02348: v_add_co_ci_u32_e64 v11, null, v11, v79, s36
    dd 0xd5207c0c, 0x0102310c    ; 02350: v_add_co_ci_u32_e64 v12, null, v12, v24, s64
    dd 0xbf870193    ; 02358: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x0106330d    ; 0235c: v_add_co_ci_u32_e64 v13, null, v13, v25, s65
    dd 0xd5207c0b, 0x0096490b    ; 02364: v_add_co_ci_u32_e64 v11, null, v11, v36, s37
    dd 0xbf870193    ; 0236c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x0112350c    ; 02370: v_add_co_ci_u32_e64 v12, null, v12, v26, s68
    dd 0xd5207c0d, 0x0116370d    ; 02378: v_add_co_ci_u32_e64 v13, null, v13, v27, s69
    dd 0xbf870193    ; 02380: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0b, 0x001aa10b    ; 02384: v_add_co_ci_u32_e64 v11, null, v11, v80, s6
    dd 0xd5207c0c, 0x0122390c    ; 0238c: v_add_co_ci_u32_e64 v12, null, v12, v28, s72
    dd 0xbf870193    ; 02394: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x01263b0d    ; 02398: v_add_co_ci_u32_e64 v13, null, v13, v29, s73
    dd 0xd5207c0b, 0x0042a30b    ; 023a0: v_add_co_ci_u32_e64 v11, null, v11, v81, s16
    dd 0xbf870193    ; 023a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x01323d0c    ; 023ac: v_add_co_ci_u32_e64 v12, null, v12, v30, s76
    dd 0xd5207c0d, 0x0136410d    ; 023b4: v_add_co_ci_u32_e64 v13, null, v13, v32, s77
    dd 0xbf870193    ; 023bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0b, 0x003e4b0b    ; 023c0: v_add_co_ci_u32_e64 v11, null, v11, v37, s15
    dd 0xd5207c0c, 0x0142430c    ; 023c8: v_add_co_ci_u32_e64 v12, null, v12, v33, s80
    dd 0xbf870193    ; 023d0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x0146450d    ; 023d4: v_add_co_ci_u32_e64 v13, null, v13, v34, s81
    dd 0xd5207c0b, 0x01aaa50b    ; 023dc: v_add_co_ci_u32_e64 v11, null, v11, v82, vcc_lo
    dd 0xbf870193    ; 023e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x004e470c    ; 023e8: v_add_co_ci_u32_e64 v12, null, v12, v35, s19
    dd 0xd5207c0d, 0x00524d0d    ; 023f0: v_add_co_ci_u32_e64 v13, null, v13, v38, s20
    dd 0xbf870193    ; 023f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0b, 0x003aa70b    ; 023fc: v_add_co_ci_u32_e64 v11, null, v11, v83, s14
    dd 0xd5207c0c, 0x005a4f0c    ; 02404: v_add_co_ci_u32_e64 v12, null, v12, v39, s22
    dd 0xbf870193    ; 0240c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0d, 0x005e510d    ; 02410: v_add_co_ci_u32_e64 v13, null, v13, v40, s23
    dd 0xd5207c09, 0x0036130b    ; 02418: v_add_co_ci_u32_e64 v9, null, v11, v9, s13
    dd 0xbf870193    ; 02420: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0b, 0x0076530c    ; 02424: v_add_co_ci_u32_e64 v11, null, v12, v41, s29
    dd 0xd5207c0c, 0x007a550d    ; 0242c: v_add_co_ci_u32_e64 v12, null, v13, v42, s30
    dd 0xbf870193    ; 02434: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x0022a909    ; 02438: v_add_co_ci_u32_e64 v9, null, v9, v84, s8
    dd 0xd5207c0b, 0x0046570b    ; 02440: v_add_co_ci_u32_e64 v11, null, v11, v43, s17
    dd 0xbf870193    ; 02448: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x008e590c    ; 0244c: v_add_co_ci_u32_e64 v12, null, v12, v44, s35
    dd 0xd5207c09, 0x0032ab09    ; 02454: v_add_co_ci_u32_e64 v9, null, v9, v85, s12
    dd 0xbf870193    ; 0245c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0b, 0x00a25b0b    ; 02460: v_add_co_ci_u32_e64 v11, null, v11, v45, s40
    dd 0xd5207c0c, 0x00a65d0c    ; 02468: v_add_co_ci_u32_e64 v12, null, v12, v46, s41
    dd 0xbf870193    ; 02470: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x002e2f09    ; 02474: v_add_co_ci_u32_e64 v9, null, v9, v23, s11
    dd 0xd5207c0b, 0x00725f0b    ; 0247c: v_add_co_ci_u32_e64 v11, null, v11, v47, s28
    dd 0xbf870193    ; 02484: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0c, 0x00b2610c    ; 02488: v_add_co_ci_u32_e64 v12, null, v12, v48, s44
    dd 0xd5207c09, 0x001ead09    ; 02490: v_add_co_ci_u32_e64 v9, null, v9, v86, s7
    dd 0xbf870193    ; 02498: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c0b, 0x00be630b    ; 0249c: v_add_co_ci_u32_e64 v11, null, v11, v49, s47
    dd 0xd5207c0c, 0x0026670c    ; 024a4: v_add_co_ci_u32_e64 v12, null, v12, v51, s9
    dd 0xbf870193    ; 024ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5207c09, 0x002aaf09    ; 024b0: v_add_co_ci_u32_e64 v9, null, v9, v87, s10
    dd 0xd5207c0b, 0x00ce690b    ; 024b8: v_add_co_ci_u32_e64 v11, null, v11, v52, s51
    dd 0xbf870223    ; 024c0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5207c0c, 0x00ca6b0c    ; 024c4: v_add_co_ci_u32_e64 v12, null, v12, v53, s50
    dd 0x4a1a00ff, 0x00000060    ; 024cc: v_add_nc_u32_e32 v13, 0x60, v0
    dd 0x7c981286    ; 024d4: v_cmp_gt_u32_e32 vcc_lo, 6, v9
    dd 0xd60b0009, 0x04250d01    ; 024d8: v_mad_u32_u24 v9, v1, 6, v9
    dd 0xd44c0000, 0x02021686    ; 024e0: v_cmp_gt_u32_e64 s0, 6, v11
    dd 0xd60b000b, 0x042d0d01    ; 024e8: v_mad_u32_u24 v11, v1, 6, v11
    dd 0x4a1e00ff, 0x00000160    ; 024f0: v_add_nc_u32_e32 v15, 0x160, v0
    dd 0xd44c0007, 0x02021886    ; 024f8: v_cmp_gt_u32_e64 s7, 6, v12
    dd 0xd60b0012, 0x04310d01    ; 02500: v_mad_u32_u24 v18, v1, 6, v12
    dd 0x4a2600ff, 0x00000260    ; 02508: v_add_nc_u32_e32 v19, 0x260, v0
    dd 0xd44c0006, 0x020200ff, 0x00000060    ; 02510: v_cmp_gt_u32_e64 s6, 0x60, v0
    dd 0xcf24910d, 0x6a09010f, 0x0b000b09    ; 0251c: v_dual_cndmask_b32 v9, v13, v9, vcc_lo :: v_dual_cndmask_b32 v11, v15, v11, s0
    dd 0xbf870113    ; 02528: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf209110, 0x00000113, 0x1007120c    ; 0252c: v_dual_mov_b32 v12, v16 :: v_dual_cndmask_b32 v16, v19, v18, s7
    dd 0xcf211106, 0x00000084, 0x0900090d    ; 02538: v_dual_mov_b32 v13, v6 :: v_dual_lshlrev_b32 v9, 4, v9
    dd 0xbf870003    ; 02544: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf211105, 0x00000084, 0x0b000b0f    ; 02548: v_dual_mov_b32 v15, v5 :: v_dual_lshlrev_b32 v11, 4, v11
    dd 0x9652ff60, 0x00000180    ; 02554: s_mul_i32 s82, s96, 0x180
    dd 0x7e0c0311    ; 0255c: v_mov_b32_e32 v6, v17
    dd 0xbf880f9f    ; 02560: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000209    ; 02564: ds_store_b128 v9, v[2:5] offset:29696
    dd 0xbf88ff83    ; 0256c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042084    ; 02570: v_lshlrev_b32_e32 v2, 4, v16
    dd 0xdb7c7400, 0x00000c0b    ; 02574: ds_store_b128 v11, v[12:15] offset:29696
    dd 0xbeb60054    ; 0257c: s_mov_b32 s54, s84
    dd 0x9608ff54, 0x00000c00    ; 02580: s_mul_i32 s8, s84, 0xc00
    dd 0x7e120305    ; 02588: v_mov_b32_e32 v9, v5
    dd 0xbf880f9f    ; 0258c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000602    ; 02590: ds_store_b128 v2, v[6:9] offset:29696
    dd 0xbfc60000    ; 02598: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0259c: s_barrier_signal -1
    dd 0xbf94ffff    ; 025a0: s_barrier_wait 0xffff
    dd 0xbe802006    ; 025a4: s_and_saveexec_b32 s0, s6
    dd 0xbfa5001c    ; 025a8: s_cbranch_execz 28
    dd 0xbe890053    ; 025ac: s_mov_b32 s9, s83
    dd 0x848a8252    ; 025b0: s_lshl_b64 s[10:11], s[82:83], 2
    dd 0x9607ff68, 0x00000060    ; 025b4: s_mul_i32 s7, s104, 0x60
    dd 0xbf88ff83    ; 025bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040084    ; 025c0: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xa98a0a56    ; 025c4: s_add_nc_u64 s[10:11], s[86:87], s[10:11]
    dd 0xd6470006, 0x020a0007    ; 025c8: v_add_lshl_u32 v6, s7, v0, 2
    dd 0x848c8208    ; 025d0: s_lshl_b64 s[12:13], s[8:9], 2
    dd 0xbf881f9f    ; 025d4: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc7400, 0x02000002    ; 025d8: ds_load_b128 v[2:5], v2 offset:29696
    dd 0xa98a0c0a    ; 025e0: s_add_nc_u64 s[10:11], s[10:11], s[12:13]
    dd 0x340e0c9f    ; 025e4: v_ashrrev_i32_e32 v7, 31, v6
    dd 0xbf870091    ; 025e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00290506    ; 025ec: v_lshl_add_u64 v[6:7], v[6:7], 2, s[10:11]
    dd 0x500c0cff, 0x00003000    ; 025f4: v_add_nc_u64_e32 v[6:7], 0x3000, v[6:7]
    dd 0xbfc60000    ; 025fc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02600: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 02604: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01080000, 0x00000006    ; 02608: global_store_b128 v[6:7], v[2:5], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 02614: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02618: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8c7e007e    ; 0261c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 02620: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 02624: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 02628: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 02630: s_barrier_wait 0xffff
    dd 0xbe872000    ; 02634: s_and_saveexec_b32 s7, s0
    dd 0xbfa50013    ; 02638: s_cbranch_execz 19
    dd 0xbf88ff83    ; 0263c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020036, 0x0004b400    ; 02640: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s54
    dd 0x8109c16b    ; 0264c: s_add_co_i32 s9, vcc_hi, -1
    dd 0xbf870009    ; 02650: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080209    ; 02654: v_mov_b32_e32 v4, s9
    dd 0xbf880f9f    ; 02658: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc058, 0x02190003, 0x00000403    ; 0265c: global_atomic_inc_u32 v3, v3, v4, s[88:89] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 02668: s_wait_loadcnt 0x0
    dd 0x7c940609    ; 0266c: v_cmp_eq_u32_e32 vcc_lo, s9, v3
    dd 0xbf88ff83    ; 02670: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 02674: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 0267c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 02680: ds_store_b32 v2, v3
    dd 0x8c7e077e    ; 02688: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbfc60000    ; 0268c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02690: s_barrier_signal -1
    dd 0xbf88ff83    ; 02694: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 02698: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 026a0: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 026a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 026a8: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 026b0: s_wait_dscnt 0x0
    dd 0x7c940480    ; 026b4: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa428e1    ; 026b8: s_cbranch_vccnz 10465
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 026bc: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 026c8: s_wait_loadcnt 0x0
    dd 0x16040298    ; 026cc: v_mul_u32_u24_e32 v2, 24, v1
    dd 0x7e060280    ; 026d0: v_mov_b32_e32 v3, 0
    dd 0x160864ff, 0x00000081    ; 026d4: v_mul_u32_u24_e32 v4, 0x81, v50
    dd 0x4a101481    ; 026dc: v_add_nc_u32_e32 v8, 1, v10
    dd 0x848a8252    ; 026e0: s_lshl_b64 s[10:11], s[82:83], 2
    dd 0xbf88ff83    ; 026e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00120480    ; 026e8: v_cndmask_b32_e64 v2, 0, v2, s4
    dd 0xa9b40a56    ; 026f0: s_add_nc_u64 s[52:53], s[86:87], s[10:11]
    dd 0x32080888    ; 026f4: v_lshrrev_b32_e32 v4, 8, v4
    dd 0x160a10ab    ; 026f8: v_mul_u32_u24_e32 v5, 43, v8
    dd 0xd60b0006, 0x02ad5708    ; 026fc: v_mad_u32_u24 v6, v8, 43, 43
    dd 0x30040482    ; 02704: v_lshlrev_b32_e32 v2, 2, v2
    dd 0x160e08ff, 0x0000005a    ; 02708: v_mul_u32_u24_e32 v7, 0x5a, v4
    dd 0xbf8704a3    ; 02710: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf555088, 0x00050088, 0x05000604    ; 02714: v_dual_lshrrev_b32 v4, 8, v5 :: v_dual_lshrrev_b32 v5, 8, v6
    dd 0xbe890053    ; 02720: s_mov_b32 s9, s83
    dd 0x84888208    ; 02724: s_lshl_b64 s[8:9], s[8:9], 2
    dd 0xbf870111    ; 02728: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x161208ff, 0x0000005a    ; 0272c: v_mul_u32_u24_e32 v9, 0x5a, v4
    dd 0xd60b000c, 0x0421ff05, 0x0000005a    ; 02734: v_mad_u32_u24 v12, v5, 0x5a, v8
    dd 0xa9880834    ; 02740: s_add_nc_u64 s[8:9], s[52:53], s[8:9]
    dd 0xbf8700a9    ; 02744: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x50080408    ; 02748: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xd6470002, 0x02121507    ; 0274c: v_add_lshl_u32 v2, v7, v10, 4
    dd 0x500c0504    ; 02754: v_add_nc_u64_e32 v[6:7], v[4:5], v[2:3]
    dd 0xd6470002, 0x020a1109    ; 02758: v_add_lshl_u32 v2, v9, v8, 2
    dd 0xbf870001    ; 02760: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x04110502    ; 02764: v_lshl_add_u64 v[10:11], v[2:3], 2, v[4:5]
    dd 0xbf881f9f    ; 0276c: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c07c, 0x00000006, 0x00300006    ; 02770: global_load_b128 v[6:9], v[6:7], off offset:12288
    dd 0xd6460002, 0x0211050c    ; 0277c: v_lshl_add_u32 v2, v12, 2, 4
    dd 0xbf880f9f    ; 02784: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x0000000a, 0x0030000a    ; 02788: global_load_b128 v[10:13], v[10:11], off offset:12288
    dd 0xd6520002, 0x04110502    ; 02794: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf880f9f    ; 0279c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00300002    ; 027a0: global_load_b128 v[2:5], v[2:3], off offset:12288
    dd 0xbfc00002    ; 027ac: s_wait_loadcnt 0x2
    dd 0x7e2402fa, 0xff016106    ; 027b0: v_mov_b32_dpp v18, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2202fa, 0xff016206    ; 027b8: v_mov_b32_dpp v17, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff016306    ; 027c0: v_mov_b32_dpp v16, v6 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e1e02fa, 0xff016406    ; 027c8: v_mov_b32_dpp v15, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff016506    ; 027d0: v_mov_b32_dpp v14, v6 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0xbfc00001    ; 027d8: s_wait_loadcnt 0x1
    dd 0x7e1a02fa, 0xff016606    ; 027dc: v_mov_b32_dpp v13, v6 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff016706    ; 027e4: v_mov_b32_dpp v9, v6 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff016806    ; 027ec: v_mov_b32_dpp v40, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff016906    ; 027f4: v_mov_b32_dpp v39, v6 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016a06    ; 027fc: v_mov_b32_dpp v38, v6 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016b06    ; 02804: v_mov_b32_dpp v37, v6 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016c06    ; 0280c: v_mov_b32_dpp v36, v6 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff016d06    ; 02814: v_mov_b32_dpp v35, v6 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff016e06    ; 0281c: v_mov_b32_dpp v34, v6 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff016f06    ; 02824: v_mov_b32_dpp v33, v6 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff01610a    ; 0282c: v_mov_b32_dpp v31, v10 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 02834: s_wait_loadcnt 0x0
    dd 0x7e4002fa, 0xff016102    ; 02838: v_mov_b32_dpp v32, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff01620a    ; 02840: v_mov_b32_dpp v29, v10 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016202    ; 02848: v_mov_b32_dpp v30, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff01630a    ; 02850: v_mov_b32_dpp v27, v10 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016302    ; 02858: v_mov_b32_dpp v28, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff01640a    ; 02860: v_mov_b32_dpp v25, v10 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016402    ; 02868: v_mov_b32_dpp v26, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff01650a    ; 02870: v_mov_b32_dpp v23, v10 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3002fa, 0xff016502    ; 02878: v_mov_b32_dpp v24, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff01660a    ; 02880: v_mov_b32_dpp v21, v10 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016602    ; 02888: v_mov_b32_dpp v22, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff01670a    ; 02890: v_mov_b32_dpp v19, v10 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff016702    ; 02898: v_mov_b32_dpp v20, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e6c02fa, 0xff01680a    ; 028a0: v_mov_b32_dpp v54, v10 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6e02fa, 0xff016802    ; 028a8: v_mov_b32_dpp v55, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6802fa, 0xff01690a    ; 028b0: v_mov_b32_dpp v52, v10 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6a02fa, 0xff016902    ; 028b8: v_mov_b32_dpp v53, v2 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6402fa, 0xff016a0a    ; 028c0: v_mov_b32_dpp v50, v10 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6602fa, 0xff016a02    ; 028c8: v_mov_b32_dpp v51, v2 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6002fa, 0xff016b0a    ; 028d0: v_mov_b32_dpp v48, v10 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e6202fa, 0xff016b02    ; 028d8: v_mov_b32_dpp v49, v2 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5c02fa, 0xff016c0a    ; 028e0: v_mov_b32_dpp v46, v10 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff016c02    ; 028e8: v_mov_b32_dpp v47, v2 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016d0a    ; 028f0: v_mov_b32_dpp v44, v10 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016d02    ; 028f8: v_mov_b32_dpp v45, v2 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016e0a    ; 02900: v_mov_b32_dpp v42, v10 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016e02    ; 02908: v_mov_b32_dpp v43, v2 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e7002fa, 0xff016f0a    ; 02910: v_mov_b32_dpp v56, v10 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016f02    ; 02918: v_mov_b32_dpp v41, v2 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0xbeb32004    ; 02920: s_and_saveexec_b32 s51, s4
    dd 0xbfa502b5    ; 02924: s_cbranch_execz 693
    dd 0x167202ff, 0x000000c4    ; 02928: v_mul_u32_u24_e32 v57, 0xc4, v1
    dd 0x7c280d02    ; 02930: v_cmp_gt_f32_e32 vcc_lo, v2, v6
    dd 0xd4140004, 0x02020d0a    ; 02934: v_cmp_gt_f32_e64 s4, v10, v6
    dd 0xd4410007, 0x02020cc1    ; 0293c: v_cmp_lt_i32_e64 s7, -1, v6
    dd 0xd41d0008, 0x02020c80    ; 02944: v_cmp_neq_f32_e64 s8, 0, v6
    dd 0xd5180005, 0x02010301    ; 0294c: v_lshlrev_b32_e64 v5, v1, 1
    dd 0xd501003a, 0x01a90280    ; 02954: v_cndmask_b32_e64 v58, 0, 1, vcc_lo
    dd 0xd501003b, 0x00110280    ; 0295c: v_cndmask_b32_e64 v59, 0, 1, s4
    dd 0xd501003c, 0x001d8281    ; 02964: v_cndmask_b32_e64 v60, 1, -1, s7
    dd 0xd60a0001, 0x04e5ff01, 0xffffff5c    ; 0296c: v_mad_i32_i24 v1, v1, 0xffffff5c, v57
    dd 0xbf870092    ; 02978: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a720d3c    ; 0297c: v_add_nc_u32_e32 v57, v60, v6
    dd 0xd5010039, 0x002272ff, 0x80000001    ; 02980: v_cndmask_b32_e64 v57, 0x80000001, v57, s8
    dd 0xbf870121    ; 0298c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249139, 0x01060139, 0x3d02063c    ; 02990: v_dual_cndmask_b32 v60, v57, v6, s1 :: v_dual_cndmask_b32 v61, v57, v6, s2
    dd 0xcf249139, 0x03060139, 0x3905063e    ; 0299c: v_dual_cndmask_b32 v62, v57, v6, s3 :: v_dual_cndmask_b32 v57, v57, v6, s5
    dd 0x7c22253c    ; 029a8: v_cmp_lt_f32_e32 vcc_lo, v60, v18
    dd 0xd4110004, 0x02023f3c    ; 029ac: v_cmp_lt_f32_e64 s4, v60, v31
    dd 0xd4110007, 0x0202413c    ; 029b4: v_cmp_lt_f32_e64 s7, v60, v32
    dd 0xd4110008, 0x0202233d    ; 029bc: v_cmp_lt_f32_e64 s8, v61, v17
    dd 0xd4110009, 0x02023b3d    ; 029c4: v_cmp_lt_f32_e64 s9, v61, v29
    dd 0xd411000a, 0x02023d3d    ; 029cc: v_cmp_lt_f32_e64 s10, v61, v30
    dd 0xd411000b, 0x0202213d    ; 029d4: v_cmp_lt_f32_e64 s11, v61, v16
    dd 0xd411000c, 0x0202373d    ; 029dc: v_cmp_lt_f32_e64 s12, v61, v27
    dd 0xd411000d, 0x0202393d    ; 029e4: v_cmp_lt_f32_e64 s13, v61, v28
    dd 0xd411000e, 0x02021f3e    ; 029ec: v_cmp_lt_f32_e64 s14, v62, v15
    dd 0xd411000f, 0x0202333e    ; 029f4: v_cmp_lt_f32_e64 s15, v62, v25
    dd 0xd4110010, 0x0202353e    ; 029fc: v_cmp_lt_f32_e64 s16, v62, v26
    dd 0xd4110011, 0x02021d3e    ; 02a04: v_cmp_lt_f32_e64 s17, v62, v14
    dd 0xd4110012, 0x02022f3e    ; 02a0c: v_cmp_lt_f32_e64 s18, v62, v23
    dd 0xd4110013, 0x0202313e    ; 02a14: v_cmp_lt_f32_e64 s19, v62, v24
    dd 0xd4110014, 0x02021b3e    ; 02a1c: v_cmp_lt_f32_e64 s20, v62, v13
    dd 0xd4110015, 0x02022b3e    ; 02a24: v_cmp_lt_f32_e64 s21, v62, v21
    dd 0xd4110016, 0x02022d3e    ; 02a2c: v_cmp_lt_f32_e64 s22, v62, v22
    dd 0xd4110017, 0x0202133e    ; 02a34: v_cmp_lt_f32_e64 s23, v62, v9
    dd 0xd4110018, 0x0202273e    ; 02a3c: v_cmp_lt_f32_e64 s24, v62, v19
    dd 0xd4110019, 0x0202293e    ; 02a44: v_cmp_lt_f32_e64 s25, v62, v20
    dd 0xd411001a, 0x02025139    ; 02a4c: v_cmp_lt_f32_e64 s26, v57, v40
    dd 0xd411001b, 0x02026d39    ; 02a54: v_cmp_lt_f32_e64 s27, v57, v54
    dd 0xd411001c, 0x02026f39    ; 02a5c: v_cmp_lt_f32_e64 s28, v57, v55
    dd 0xd411001d, 0x02024f39    ; 02a64: v_cmp_lt_f32_e64 s29, v57, v39
    dd 0xd411001e, 0x02026939    ; 02a6c: v_cmp_lt_f32_e64 s30, v57, v52
    dd 0xd411001f, 0x02026b39    ; 02a74: v_cmp_lt_f32_e64 s31, v57, v53
    dd 0xd4110021, 0x02024d39    ; 02a7c: v_cmp_lt_f32_e64 s33, v57, v38
    dd 0xd4110022, 0x02026539    ; 02a84: v_cmp_lt_f32_e64 s34, v57, v50
    dd 0xd4110023, 0x02026739    ; 02a8c: v_cmp_lt_f32_e64 s35, v57, v51
    dd 0xd4110024, 0x02024b39    ; 02a94: v_cmp_lt_f32_e64 s36, v57, v37
    dd 0xd4110025, 0x02026139    ; 02a9c: v_cmp_lt_f32_e64 s37, v57, v48
    dd 0xd4110026, 0x02026339    ; 02aa4: v_cmp_lt_f32_e64 s38, v57, v49
    dd 0xd4110027, 0x02024939    ; 02aac: v_cmp_lt_f32_e64 s39, v57, v36
    dd 0xd4110028, 0x02025d39    ; 02ab4: v_cmp_lt_f32_e64 s40, v57, v46
    dd 0xd4110029, 0x02025f39    ; 02abc: v_cmp_lt_f32_e64 s41, v57, v47
    dd 0xd411002a, 0x02024739    ; 02ac4: v_cmp_lt_f32_e64 s42, v57, v35
    dd 0xd411002b, 0x02025939    ; 02acc: v_cmp_lt_f32_e64 s43, v57, v44
    dd 0xd411002c, 0x02025b39    ; 02ad4: v_cmp_lt_f32_e64 s44, v57, v45
    dd 0xd411002d, 0x02024539    ; 02adc: v_cmp_lt_f32_e64 s45, v57, v34
    dd 0xd411002e, 0x02025539    ; 02ae4: v_cmp_lt_f32_e64 s46, v57, v42
    dd 0xd411002f, 0x02025739    ; 02aec: v_cmp_lt_f32_e64 s47, v57, v43
    dd 0xd4110030, 0x02024339    ; 02af4: v_cmp_lt_f32_e64 s48, v57, v33
    dd 0xd4110031, 0x02027139    ; 02afc: v_cmp_lt_f32_e64 s49, v57, v56
    dd 0xd4110032, 0x02025339    ; 02b04: v_cmp_lt_f32_e64 s50, v57, v41
    dd 0xd5207c39, 0x01aa773a    ; 02b0c: v_add_co_ci_u32_e64 v57, null, v58, v59, vcc_lo
    dd 0xd501003a, 0x00110280    ; 02b14: v_cndmask_b32_e64 v58, 0, 1, s4
    dd 0xd501003b, 0x00210280    ; 02b1c: v_cndmask_b32_e64 v59, 0, 1, s8
    dd 0xd501003c, 0x00290280    ; 02b24: v_cndmask_b32_e64 v60, 0, 1, s10
    dd 0xd501003d, 0x00310280    ; 02b2c: v_cndmask_b32_e64 v61, 0, 1, s12
    dd 0xd501003e, 0x00390280    ; 02b34: v_cndmask_b32_e64 v62, 0, 1, s14
    dd 0xd501003f, 0x00410280    ; 02b3c: v_cndmask_b32_e64 v63, 0, 1, s16
    dd 0xd5010040, 0x00490280    ; 02b44: v_cndmask_b32_e64 v64, 0, 1, s18
    dd 0xd5010041, 0x00510280    ; 02b4c: v_cndmask_b32_e64 v65, 0, 1, s20
    dd 0xd5010042, 0x00590280    ; 02b54: v_cndmask_b32_e64 v66, 0, 1, s22
    dd 0xd5010043, 0x00610280    ; 02b5c: v_cndmask_b32_e64 v67, 0, 1, s24
    dd 0xd5010044, 0x00690280    ; 02b64: v_cndmask_b32_e64 v68, 0, 1, s26
    dd 0xd5010045, 0x00710280    ; 02b6c: v_cndmask_b32_e64 v69, 0, 1, s28
    dd 0xd5010046, 0x00790280    ; 02b74: v_cndmask_b32_e64 v70, 0, 1, s30
    dd 0xd5010047, 0x00850280    ; 02b7c: v_cndmask_b32_e64 v71, 0, 1, s33
    dd 0xd5010048, 0x008d0280    ; 02b84: v_cndmask_b32_e64 v72, 0, 1, s35
    dd 0xd5010049, 0x00950280    ; 02b8c: v_cndmask_b32_e64 v73, 0, 1, s37
    dd 0xd501004a, 0x009d0280    ; 02b94: v_cndmask_b32_e64 v74, 0, 1, s39
    dd 0xd501004b, 0x00a50280    ; 02b9c: v_cndmask_b32_e64 v75, 0, 1, s41
    dd 0xd501004c, 0x00ad0280    ; 02ba4: v_cndmask_b32_e64 v76, 0, 1, s43
    dd 0xd501004d, 0x00b50280    ; 02bac: v_cndmask_b32_e64 v77, 0, 1, s45
    dd 0xd501004e, 0x00bd0280    ; 02bb4: v_cndmask_b32_e64 v78, 0, 1, s47
    dd 0xd501004f, 0x00c50280    ; 02bbc: v_cndmask_b32_e64 v79, 0, 1, s49
    dd 0xd5207c39, 0x001e7539    ; 02bc4: v_add_co_ci_u32_e64 v57, null, v57, v58, s7
    dd 0xbf870091    ; 02bcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00267739    ; 02bd0: v_add_co_ci_u32_e64 v57, null, v57, v59, s9
    dd 0xd5207c39, 0x002e7939    ; 02bd8: v_add_co_ci_u32_e64 v57, null, v57, v60, s11
    dd 0xbf870091    ; 02be0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00367b39    ; 02be4: v_add_co_ci_u32_e64 v57, null, v57, v61, s13
    dd 0xd5207c39, 0x003e7d39    ; 02bec: v_add_co_ci_u32_e64 v57, null, v57, v62, s15
    dd 0xbf870091    ; 02bf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00467f39    ; 02bf8: v_add_co_ci_u32_e64 v57, null, v57, v63, s17
    dd 0xd5207c39, 0x004e8139    ; 02c00: v_add_co_ci_u32_e64 v57, null, v57, v64, s19
    dd 0xbf870091    ; 02c08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00568339    ; 02c0c: v_add_co_ci_u32_e64 v57, null, v57, v65, s21
    dd 0xd5207c39, 0x005e8539    ; 02c14: v_add_co_ci_u32_e64 v57, null, v57, v66, s23
    dd 0xbf870091    ; 02c1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00668739    ; 02c20: v_add_co_ci_u32_e64 v57, null, v57, v67, s25
    dd 0xd5207c39, 0x006e8939    ; 02c28: v_add_co_ci_u32_e64 v57, null, v57, v68, s27
    dd 0xbf870091    ; 02c30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00768b39    ; 02c34: v_add_co_ci_u32_e64 v57, null, v57, v69, s29
    dd 0xd5207c39, 0x007e8d39    ; 02c3c: v_add_co_ci_u32_e64 v57, null, v57, v70, s31
    dd 0xbf870091    ; 02c44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x008a8f39    ; 02c48: v_add_co_ci_u32_e64 v57, null, v57, v71, s34
    dd 0xd5207c39, 0x00929139    ; 02c50: v_add_co_ci_u32_e64 v57, null, v57, v72, s36
    dd 0xbf870091    ; 02c58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x009a9339    ; 02c5c: v_add_co_ci_u32_e64 v57, null, v57, v73, s38
    dd 0xd5207c39, 0x00a29539    ; 02c64: v_add_co_ci_u32_e64 v57, null, v57, v74, s40
    dd 0xbf870091    ; 02c6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00aa9739    ; 02c70: v_add_co_ci_u32_e64 v57, null, v57, v75, s42
    dd 0xd5207c39, 0x00b29939    ; 02c78: v_add_co_ci_u32_e64 v57, null, v57, v76, s44
    dd 0xbf870091    ; 02c80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c39, 0x00ba9b39    ; 02c84: v_add_co_ci_u32_e64 v57, null, v57, v77, s46
    dd 0xd5207c39, 0x00c29d39    ; 02c8c: v_add_co_ci_u32_e64 v57, null, v57, v78, s48
    dd 0xbf870001    ; 02c94: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c39, 0x00ca9f39    ; 02c98: v_add_co_ci_u32_e64 v57, null, v57, v79, s50
    dd 0xbe84007e    ; 02ca0: s_mov_b32 s4, exec_lo
    dd 0x7d987286    ; 02ca4: v_cmpx_gt_u32_e32 6, v57
    dd 0xbfa50008    ; 02ca8: s_cbranch_execz 8
    dd 0x30741082    ; 02cac: v_lshlrev_b32_e32 v58, 2, v8
    dd 0xd6460039, 0x04050539    ; 02cb0: v_lshl_add_u32 v57, v57, 2, v1
    dd 0xbf880f9f    ; 02cb8: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x00080739    ; 02cbc: ds_store_2addr_stride64_b32 v57, v7, v8 offset0:170 offset1:172
    dd 0xd8286200, 0x0000053a    ; 02cc4: ds_or_b32 v58, v5 offset:25088
    dd 0x8c7e047e    ; 02ccc: s_or_b32 exec_lo, exec_lo, s4
    dd 0x7c2c1506    ; 02cd0: v_cmp_ge_f32_e32 vcc_lo, v6, v10
    dd 0xd4140004, 0x02021502    ; 02cd4: v_cmp_gt_f32_e64 s4, v2, v10
    dd 0xd4410007, 0x020214c1    ; 02cdc: v_cmp_lt_i32_e64 s7, -1, v10
    dd 0xd4410008, 0x020204c1    ; 02ce4: v_cmp_lt_i32_e64 s8, -1, v2
    dd 0xd41d0009, 0x02020480    ; 02cec: v_cmp_neq_f32_e64 s9, 0, v2
    dd 0xd41d000a, 0x02021480    ; 02cf4: v_cmp_neq_f32_e64 s10, 0, v10
    dd 0xbf88ff83    ; 02cfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010039, 0x01a90280    ; 02d00: v_cndmask_b32_e64 v57, 0, 1, vcc_lo
    dd 0xd501003a, 0x00110280    ; 02d08: v_cndmask_b32_e64 v58, 0, 1, s4
    dd 0xd5010007, 0x00218281    ; 02d10: v_cndmask_b32_e64 v7, 1, -1, s8
    dd 0xd5010008, 0x001d8281    ; 02d18: v_cndmask_b32_e64 v8, 1, -1, s7
    dd 0xbf870002    ; 02d20: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0e0507    ; 02d24: v_add_nc_u32_e32 v7, v7, v2
    dd 0xbe8400ff, 0x80000001    ; 02d28: s_mov_b32 s4, 0x80000001
    dd 0xbf870481    ; 02d30: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf409108, 0x000a0004, 0x0809073b    ; 02d34: v_dual_add_nc_u32 v59, v8, v10 :: v_dual_cndmask_b32 v8, s4, v7, s9
    dd 0xbf870111    ; 02d40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501003b, 0x002a76ff, 0x80000001    ; 02d44: v_cndmask_b32_e64 v59, 0x80000001, v59, s10
    dd 0xd5010007, 0x00160508    ; 02d50: v_cndmask_b32_e64 v7, v8, v2, s5
    dd 0xbf8701a2    ; 02d58: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf24913b, 0x010a013b, 0x3d020a3c    ; 02d5c: v_dual_cndmask_b32 v60, v59, v10, s1 :: v_dual_cndmask_b32 v61, v59, v10, s2
    dd 0xcf24913b, 0x030a013b, 0x3b050a3e    ; 02d68: v_dual_cndmask_b32 v62, v59, v10, s3 :: v_dual_cndmask_b32 v59, v59, v10, s5
    dd 0x7c227107    ; 02d74: v_cmp_lt_f32_e32 vcc_lo, v7, v56
    dd 0xbf870003    ; 02d78: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd4110004, 0x0202253c    ; 02d7c: v_cmp_lt_f32_e64 s4, v60, v18
    dd 0xd4110005, 0x02023f3c    ; 02d84: v_cmp_lt_f32_e64 s5, v60, v31
    dd 0xd4110007, 0x0202413c    ; 02d8c: v_cmp_lt_f32_e64 s7, v60, v32
    dd 0xd4110008, 0x0202233d    ; 02d94: v_cmp_lt_f32_e64 s8, v61, v17
    dd 0xd4110009, 0x02023b3d    ; 02d9c: v_cmp_lt_f32_e64 s9, v61, v29
    dd 0xd411000a, 0x02023d3d    ; 02da4: v_cmp_lt_f32_e64 s10, v61, v30
    dd 0xd411000b, 0x0202213d    ; 02dac: v_cmp_lt_f32_e64 s11, v61, v16
    dd 0xd411000c, 0x0202373d    ; 02db4: v_cmp_lt_f32_e64 s12, v61, v27
    dd 0xd411000d, 0x0202393d    ; 02dbc: v_cmp_lt_f32_e64 s13, v61, v28
    dd 0xd411000e, 0x02021f3e    ; 02dc4: v_cmp_lt_f32_e64 s14, v62, v15
    dd 0xd411000f, 0x0202333e    ; 02dcc: v_cmp_lt_f32_e64 s15, v62, v25
    dd 0xd4110010, 0x0202353e    ; 02dd4: v_cmp_lt_f32_e64 s16, v62, v26
    dd 0xd4110011, 0x02021d3e    ; 02ddc: v_cmp_lt_f32_e64 s17, v62, v14
    dd 0xd4110012, 0x02022f3e    ; 02de4: v_cmp_lt_f32_e64 s18, v62, v23
    dd 0xd4110013, 0x0202313e    ; 02dec: v_cmp_lt_f32_e64 s19, v62, v24
    dd 0xd4110014, 0x02021b3e    ; 02df4: v_cmp_lt_f32_e64 s20, v62, v13
    dd 0xd4110015, 0x02022b3e    ; 02dfc: v_cmp_lt_f32_e64 s21, v62, v21
    dd 0xd4110016, 0x02022d3e    ; 02e04: v_cmp_lt_f32_e64 s22, v62, v22
    dd 0xd4110017, 0x0202133e    ; 02e0c: v_cmp_lt_f32_e64 s23, v62, v9
    dd 0xd4110018, 0x0202273e    ; 02e14: v_cmp_lt_f32_e64 s24, v62, v19
    dd 0xd4110019, 0x0202293e    ; 02e1c: v_cmp_lt_f32_e64 s25, v62, v20
    dd 0xd411001a, 0x0202513b    ; 02e24: v_cmp_lt_f32_e64 s26, v59, v40
    dd 0xd411001b, 0x02026d3b    ; 02e2c: v_cmp_lt_f32_e64 s27, v59, v54
    dd 0xd411001c, 0x02026f3b    ; 02e34: v_cmp_lt_f32_e64 s28, v59, v55
    dd 0xd411001d, 0x02024f3b    ; 02e3c: v_cmp_lt_f32_e64 s29, v59, v39
    dd 0xd411001e, 0x0202693b    ; 02e44: v_cmp_lt_f32_e64 s30, v59, v52
    dd 0xd411001f, 0x02026b3b    ; 02e4c: v_cmp_lt_f32_e64 s31, v59, v53
    dd 0xd4110021, 0x02024d3b    ; 02e54: v_cmp_lt_f32_e64 s33, v59, v38
    dd 0xd4110022, 0x0202653b    ; 02e5c: v_cmp_lt_f32_e64 s34, v59, v50
    dd 0xd4110023, 0x0202673b    ; 02e64: v_cmp_lt_f32_e64 s35, v59, v51
    dd 0xd4110024, 0x02024b3b    ; 02e6c: v_cmp_lt_f32_e64 s36, v59, v37
    dd 0xd4110025, 0x0202613b    ; 02e74: v_cmp_lt_f32_e64 s37, v59, v48
    dd 0xd4110026, 0x0202633b    ; 02e7c: v_cmp_lt_f32_e64 s38, v59, v49
    dd 0xd4110027, 0x0202493b    ; 02e84: v_cmp_lt_f32_e64 s39, v59, v36
    dd 0xd4110028, 0x02025d3b    ; 02e8c: v_cmp_lt_f32_e64 s40, v59, v46
    dd 0xd4110029, 0x02025f3b    ; 02e94: v_cmp_lt_f32_e64 s41, v59, v47
    dd 0xd411002a, 0x0202473b    ; 02e9c: v_cmp_lt_f32_e64 s42, v59, v35
    dd 0xd411002b, 0x0202593b    ; 02ea4: v_cmp_lt_f32_e64 s43, v59, v44
    dd 0xd411002c, 0x02025b3b    ; 02eac: v_cmp_lt_f32_e64 s44, v59, v45
    dd 0xd411002d, 0x0202453b    ; 02eb4: v_cmp_lt_f32_e64 s45, v59, v34
    dd 0xd411002e, 0x0202553b    ; 02ebc: v_cmp_lt_f32_e64 s46, v59, v42
    dd 0xd411002f, 0x0202573b    ; 02ec4: v_cmp_lt_f32_e64 s47, v59, v43
    dd 0xd4110030, 0x0202433b    ; 02ecc: v_cmp_lt_f32_e64 s48, v59, v33
    dd 0xd4110031, 0x0202713b    ; 02ed4: v_cmp_lt_f32_e64 s49, v59, v56
    dd 0xd4110032, 0x0202533b    ; 02edc: v_cmp_lt_f32_e64 s50, v59, v41
    dd 0xd5207c38, 0x0012733a    ; 02ee4: v_add_co_ci_u32_e64 v56, null, v58, v57, s4
    dd 0xd5010039, 0x00150280    ; 02eec: v_cndmask_b32_e64 v57, 0, 1, s5
    dd 0xd501003a, 0x00210280    ; 02ef4: v_cndmask_b32_e64 v58, 0, 1, s8
    dd 0xd501003b, 0x00290280    ; 02efc: v_cndmask_b32_e64 v59, 0, 1, s10
    dd 0xd501003c, 0x00310280    ; 02f04: v_cndmask_b32_e64 v60, 0, 1, s12
    dd 0xd501003d, 0x00390280    ; 02f0c: v_cndmask_b32_e64 v61, 0, 1, s14
    dd 0xd501003e, 0x00410280    ; 02f14: v_cndmask_b32_e64 v62, 0, 1, s16
    dd 0xd501003f, 0x00490280    ; 02f1c: v_cndmask_b32_e64 v63, 0, 1, s18
    dd 0xd5010040, 0x00510280    ; 02f24: v_cndmask_b32_e64 v64, 0, 1, s20
    dd 0xd5010041, 0x00590280    ; 02f2c: v_cndmask_b32_e64 v65, 0, 1, s22
    dd 0xd5010042, 0x00610280    ; 02f34: v_cndmask_b32_e64 v66, 0, 1, s24
    dd 0xd5010043, 0x00690280    ; 02f3c: v_cndmask_b32_e64 v67, 0, 1, s26
    dd 0xd5010044, 0x00710280    ; 02f44: v_cndmask_b32_e64 v68, 0, 1, s28
    dd 0xd5010045, 0x00790280    ; 02f4c: v_cndmask_b32_e64 v69, 0, 1, s30
    dd 0xd5010046, 0x00850280    ; 02f54: v_cndmask_b32_e64 v70, 0, 1, s33
    dd 0xd5010047, 0x008d0280    ; 02f5c: v_cndmask_b32_e64 v71, 0, 1, s35
    dd 0xd5010048, 0x00950280    ; 02f64: v_cndmask_b32_e64 v72, 0, 1, s37
    dd 0xd5010049, 0x009d0280    ; 02f6c: v_cndmask_b32_e64 v73, 0, 1, s39
    dd 0xd501004a, 0x00a50280    ; 02f74: v_cndmask_b32_e64 v74, 0, 1, s41
    dd 0xd501004b, 0x00ad0280    ; 02f7c: v_cndmask_b32_e64 v75, 0, 1, s43
    dd 0xd501004c, 0x00b50280    ; 02f84: v_cndmask_b32_e64 v76, 0, 1, s45
    dd 0xd501004d, 0x00bd0280    ; 02f8c: v_cndmask_b32_e64 v77, 0, 1, s47
    dd 0xd501004e, 0x00c50280    ; 02f94: v_cndmask_b32_e64 v78, 0, 1, s49
    dd 0xd5207c38, 0x001e7338    ; 02f9c: v_add_co_ci_u32_e64 v56, null, v56, v57, s7
    dd 0xbf870091    ; 02fa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00267538    ; 02fa8: v_add_co_ci_u32_e64 v56, null, v56, v58, s9
    dd 0xd5207c38, 0x002e7738    ; 02fb0: v_add_co_ci_u32_e64 v56, null, v56, v59, s11
    dd 0xbf870091    ; 02fb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00367938    ; 02fbc: v_add_co_ci_u32_e64 v56, null, v56, v60, s13
    dd 0xd5207c38, 0x003e7b38    ; 02fc4: v_add_co_ci_u32_e64 v56, null, v56, v61, s15
    dd 0xbf870091    ; 02fcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00467d38    ; 02fd0: v_add_co_ci_u32_e64 v56, null, v56, v62, s17
    dd 0xd5207c38, 0x004e7f38    ; 02fd8: v_add_co_ci_u32_e64 v56, null, v56, v63, s19
    dd 0xbf870091    ; 02fe0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00568138    ; 02fe4: v_add_co_ci_u32_e64 v56, null, v56, v64, s21
    dd 0xd5207c38, 0x005e8338    ; 02fec: v_add_co_ci_u32_e64 v56, null, v56, v65, s23
    dd 0xbf870091    ; 02ff4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00668538    ; 02ff8: v_add_co_ci_u32_e64 v56, null, v56, v66, s25
    dd 0xd5207c38, 0x006e8738    ; 03000: v_add_co_ci_u32_e64 v56, null, v56, v67, s27
    dd 0xbf870091    ; 03008: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00768938    ; 0300c: v_add_co_ci_u32_e64 v56, null, v56, v68, s29
    dd 0xd5207c38, 0x007e8b38    ; 03014: v_add_co_ci_u32_e64 v56, null, v56, v69, s31
    dd 0xbf870091    ; 0301c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x008a8d38    ; 03020: v_add_co_ci_u32_e64 v56, null, v56, v70, s34
    dd 0xd5207c38, 0x00928f38    ; 03028: v_add_co_ci_u32_e64 v56, null, v56, v71, s36
    dd 0xbf870091    ; 03030: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x009a9138    ; 03034: v_add_co_ci_u32_e64 v56, null, v56, v72, s38
    dd 0xd5207c38, 0x00a29338    ; 0303c: v_add_co_ci_u32_e64 v56, null, v56, v73, s40
    dd 0xbf870091    ; 03044: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00aa9538    ; 03048: v_add_co_ci_u32_e64 v56, null, v56, v74, s42
    dd 0xd5207c38, 0x00b29738    ; 03050: v_add_co_ci_u32_e64 v56, null, v56, v75, s44
    dd 0xbf870091    ; 03058: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c38, 0x00ba9938    ; 0305c: v_add_co_ci_u32_e64 v56, null, v56, v76, s46
    dd 0xd5207c38, 0x00c29b38    ; 03064: v_add_co_ci_u32_e64 v56, null, v56, v77, s48
    dd 0xbf870001    ; 0306c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c38, 0x00ca9d38    ; 03070: v_add_co_ci_u32_e64 v56, null, v56, v78, s50
    dd 0xbe85007e    ; 03078: s_mov_b32 s5, exec_lo
    dd 0x7d987086    ; 0307c: v_cmpx_gt_u32_e32 6, v56
    dd 0xbfa50008    ; 03080: s_cbranch_execz 8
    dd 0x30721882    ; 03084: v_lshlrev_b32_e32 v57, 2, v12
    dd 0xd6460038, 0x04050538    ; 03088: v_lshl_add_u32 v56, v56, 2, v1
    dd 0xbf880f9f    ; 03090: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x000c0b38    ; 03094: ds_store_2addr_stride64_b32 v56, v11, v12 offset0:170 offset1:172
    dd 0xd8286200, 0x00000539    ; 0309c: ds_or_b32 v57, v5 offset:25088
    dd 0x8c7e057e    ; 030a4: s_or_b32 exec_lo, exec_lo, s5
    dd 0xd4160004, 0x02020506    ; 030a8: v_cmp_ge_f32_e64 s4, v6, v2
    dd 0xd4160005, 0x0202050a    ; 030b0: v_cmp_ge_f32_e64 s5, v10, v2
    dd 0xcf249108, 0x01020108, 0x0a020206    ; 030b8: v_dual_cndmask_b32 v6, v8, v2, s1 :: v_dual_cndmask_b32 v10, v8, v2, s2
    dd 0xd5010002, 0x000e0508    ; 030c4: v_cndmask_b32_e64 v2, v8, v2, s3
    dd 0xd4110001, 0x02025107    ; 030cc: v_cmp_lt_f32_e64 s1, v7, v40
    dd 0xd4110002, 0x02026d07    ; 030d4: v_cmp_lt_f32_e64 s2, v7, v54
    dd 0xd4110003, 0x02026f07    ; 030dc: v_cmp_lt_f32_e64 s3, v7, v55
    dd 0xd4110007, 0x02024f07    ; 030e4: v_cmp_lt_f32_e64 s7, v7, v39
    dd 0xd4110008, 0x02026907    ; 030ec: v_cmp_lt_f32_e64 s8, v7, v52
    dd 0xd4110009, 0x02026b07    ; 030f4: v_cmp_lt_f32_e64 s9, v7, v53
    dd 0xd411000a, 0x02024d07    ; 030fc: v_cmp_lt_f32_e64 s10, v7, v38
    dd 0xd411000b, 0x02026507    ; 03104: v_cmp_lt_f32_e64 s11, v7, v50
    dd 0xd411000c, 0x02026707    ; 0310c: v_cmp_lt_f32_e64 s12, v7, v51
    dd 0xd411000d, 0x02024b07    ; 03114: v_cmp_lt_f32_e64 s13, v7, v37
    dd 0xd411000e, 0x02026107    ; 0311c: v_cmp_lt_f32_e64 s14, v7, v48
    dd 0xd411000f, 0x02026307    ; 03124: v_cmp_lt_f32_e64 s15, v7, v49
    dd 0xd4110010, 0x02024907    ; 0312c: v_cmp_lt_f32_e64 s16, v7, v36
    dd 0xd4110011, 0x02025d07    ; 03134: v_cmp_lt_f32_e64 s17, v7, v46
    dd 0xd4110012, 0x02025f07    ; 0313c: v_cmp_lt_f32_e64 s18, v7, v47
    dd 0xd4110013, 0x02024707    ; 03144: v_cmp_lt_f32_e64 s19, v7, v35
    dd 0xd4110014, 0x02025907    ; 0314c: v_cmp_lt_f32_e64 s20, v7, v44
    dd 0xd4110015, 0x02025b07    ; 03154: v_cmp_lt_f32_e64 s21, v7, v45
    dd 0xd4110016, 0x02024507    ; 0315c: v_cmp_lt_f32_e64 s22, v7, v34
    dd 0xd4110017, 0x02025507    ; 03164: v_cmp_lt_f32_e64 s23, v7, v42
    dd 0xd4110018, 0x02025707    ; 0316c: v_cmp_lt_f32_e64 s24, v7, v43
    dd 0xd4110019, 0x02024307    ; 03174: v_cmp_lt_f32_e64 s25, v7, v33
    dd 0xd5010008, 0x01a90280    ; 0317c: v_cndmask_b32_e64 v8, 0, 1, vcc_lo
    dd 0x7c225307    ; 03184: v_cmp_lt_f32_e32 vcc_lo, v7, v41
    dd 0xd5010007, 0x00110280    ; 03188: v_cndmask_b32_e64 v7, 0, 1, s4
    dd 0xbf88ff87    ; 03190: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd501000b, 0x00150280    ; 03194: v_cndmask_b32_e64 v11, 0, 1, s5
    dd 0xd4110004, 0x02022506    ; 0319c: v_cmp_lt_f32_e64 s4, v6, v18
    dd 0xd4110005, 0x02023f06    ; 031a4: v_cmp_lt_f32_e64 s5, v6, v31
    dd 0xd411001a, 0x02024106    ; 031ac: v_cmp_lt_f32_e64 s26, v6, v32
    dd 0xd411001b, 0x0202230a    ; 031b4: v_cmp_lt_f32_e64 s27, v10, v17
    dd 0xd411001c, 0x02023b0a    ; 031bc: v_cmp_lt_f32_e64 s28, v10, v29
    dd 0xd411001d, 0x02023d0a    ; 031c4: v_cmp_lt_f32_e64 s29, v10, v30
    dd 0xd411001e, 0x0202210a    ; 031cc: v_cmp_lt_f32_e64 s30, v10, v16
    dd 0xd411001f, 0x0202370a    ; 031d4: v_cmp_lt_f32_e64 s31, v10, v27
    dd 0xd4110021, 0x0202390a    ; 031dc: v_cmp_lt_f32_e64 s33, v10, v28
    dd 0xd4110022, 0x02021f02    ; 031e4: v_cmp_lt_f32_e64 s34, v2, v15
    dd 0xd4110023, 0x02023302    ; 031ec: v_cmp_lt_f32_e64 s35, v2, v25
    dd 0xd4110024, 0x02023502    ; 031f4: v_cmp_lt_f32_e64 s36, v2, v26
    dd 0xd4110025, 0x02021d02    ; 031fc: v_cmp_lt_f32_e64 s37, v2, v14
    dd 0xd4110026, 0x02022f02    ; 03204: v_cmp_lt_f32_e64 s38, v2, v23
    dd 0xd4110027, 0x02023102    ; 0320c: v_cmp_lt_f32_e64 s39, v2, v24
    dd 0xd4110028, 0x02021b02    ; 03214: v_cmp_lt_f32_e64 s40, v2, v13
    dd 0xd4110029, 0x02022b02    ; 0321c: v_cmp_lt_f32_e64 s41, v2, v21
    dd 0xd411002a, 0x02022d02    ; 03224: v_cmp_lt_f32_e64 s42, v2, v22
    dd 0xd411002b, 0x02021302    ; 0322c: v_cmp_lt_f32_e64 s43, v2, v9
    dd 0xd411002c, 0x02022702    ; 03234: v_cmp_lt_f32_e64 s44, v2, v19
    dd 0xd411002d, 0x02022902    ; 0323c: v_cmp_lt_f32_e64 s45, v2, v20
    dd 0xd5010002, 0x00050280    ; 03244: v_cndmask_b32_e64 v2, 0, 1, s1
    dd 0xd5010006, 0x000d0280    ; 0324c: v_cndmask_b32_e64 v6, 0, 1, s3
    dd 0xd5010009, 0x00210280    ; 03254: v_cndmask_b32_e64 v9, 0, 1, s8
    dd 0xd501000a, 0x00290280    ; 0325c: v_cndmask_b32_e64 v10, 0, 1, s10
    dd 0xd501000c, 0x00310280    ; 03264: v_cndmask_b32_e64 v12, 0, 1, s12
    dd 0xd501000d, 0x00390280    ; 0326c: v_cndmask_b32_e64 v13, 0, 1, s14
    dd 0xd501000e, 0x00410280    ; 03274: v_cndmask_b32_e64 v14, 0, 1, s16
    dd 0xd501000f, 0x00490280    ; 0327c: v_cndmask_b32_e64 v15, 0, 1, s18
    dd 0xd5010010, 0x00510280    ; 03284: v_cndmask_b32_e64 v16, 0, 1, s20
    dd 0xd5010011, 0x00590280    ; 0328c: v_cndmask_b32_e64 v17, 0, 1, s22
    dd 0xd5010012, 0x00610280    ; 03294: v_cndmask_b32_e64 v18, 0, 1, s24
    dd 0xd5207c07, 0x00121707    ; 0329c: v_add_co_ci_u32_e64 v7, null, v7, v11, s4
    dd 0xd501000b, 0x00150280    ; 032a4: v_cndmask_b32_e64 v11, 0, 1, s5
    dd 0xd5010013, 0x006d0280    ; 032ac: v_cndmask_b32_e64 v19, 0, 1, s27
    dd 0xd5010014, 0x00750280    ; 032b4: v_cndmask_b32_e64 v20, 0, 1, s29
    dd 0xd5010015, 0x007d0280    ; 032bc: v_cndmask_b32_e64 v21, 0, 1, s31
    dd 0xd5010016, 0x00890280    ; 032c4: v_cndmask_b32_e64 v22, 0, 1, s34
    dd 0xd5010017, 0x00910280    ; 032cc: v_cndmask_b32_e64 v23, 0, 1, s36
    dd 0xd5010018, 0x00990280    ; 032d4: v_cndmask_b32_e64 v24, 0, 1, s38
    dd 0xd5010019, 0x00a10280    ; 032dc: v_cndmask_b32_e64 v25, 0, 1, s40
    dd 0xd501001a, 0x00a90280    ; 032e4: v_cndmask_b32_e64 v26, 0, 1, s42
    dd 0xd501001b, 0x00b10280    ; 032ec: v_cndmask_b32_e64 v27, 0, 1, s44
    dd 0xd5207c07, 0x006a1707    ; 032f4: v_add_co_ci_u32_e64 v7, null, v7, v11, s26
    dd 0xbf870091    ; 032fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00722707    ; 03300: v_add_co_ci_u32_e64 v7, null, v7, v19, s28
    dd 0xd5207c07, 0x007a2907    ; 03308: v_add_co_ci_u32_e64 v7, null, v7, v20, s30
    dd 0xbf870091    ; 03310: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00862b07    ; 03314: v_add_co_ci_u32_e64 v7, null, v7, v21, s33
    dd 0xd5207c07, 0x008e2d07    ; 0331c: v_add_co_ci_u32_e64 v7, null, v7, v22, s35
    dd 0xbf870091    ; 03324: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00962f07    ; 03328: v_add_co_ci_u32_e64 v7, null, v7, v23, s37
    dd 0xd5207c07, 0x009e3107    ; 03330: v_add_co_ci_u32_e64 v7, null, v7, v24, s39
    dd 0xbf870091    ; 03338: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00a63307    ; 0333c: v_add_co_ci_u32_e64 v7, null, v7, v25, s41
    dd 0xd5207c07, 0x00ae3507    ; 03344: v_add_co_ci_u32_e64 v7, null, v7, v26, s43
    dd 0xbf870091    ; 0334c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c07, 0x00b63707    ; 03350: v_add_co_ci_u32_e64 v7, null, v7, v27, s45
    dd 0xd5207c02, 0x000a0507    ; 03358: v_add_co_ci_u32_e64 v2, null, v7, v2, s2
    dd 0xbf870091    ; 03360: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x001e0d02    ; 03364: v_add_co_ci_u32_e64 v2, null, v2, v6, s7
    dd 0xd5207c02, 0x00261302    ; 0336c: v_add_co_ci_u32_e64 v2, null, v2, v9, s9
    dd 0xbf870091    ; 03374: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x002e1502    ; 03378: v_add_co_ci_u32_e64 v2, null, v2, v10, s11
    dd 0xd5207c02, 0x00361902    ; 03380: v_add_co_ci_u32_e64 v2, null, v2, v12, s13
    dd 0xbf870091    ; 03388: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x003e1b02    ; 0338c: v_add_co_ci_u32_e64 v2, null, v2, v13, s15
    dd 0xd5207c02, 0x00461d02    ; 03394: v_add_co_ci_u32_e64 v2, null, v2, v14, s17
    dd 0xbf870091    ; 0339c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x004e1f02    ; 033a0: v_add_co_ci_u32_e64 v2, null, v2, v15, s19
    dd 0xd5207c02, 0x00562102    ; 033a8: v_add_co_ci_u32_e64 v2, null, v2, v16, s21
    dd 0xbf870091    ; 033b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x005e2302    ; 033b4: v_add_co_ci_u32_e64 v2, null, v2, v17, s23
    dd 0xd5207c02, 0x00662502    ; 033bc: v_add_co_ci_u32_e64 v2, null, v2, v18, s25
    dd 0xbf870091    ; 033c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x01aa1102    ; 033c8: v_add_co_ci_u32_e64 v2, null, v2, v8, vcc_lo
    dd 0x7c980486    ; 033d0: v_cmp_gt_u32_e32 vcc_lo, 6, v2
    dd 0x8b7e6a7e    ; 033d4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50008    ; 033d8: s_cbranch_execz 8
    dd 0x300c0882    ; 033dc: v_lshlrev_b32_e32 v6, 2, v4
    dd 0xd6460001, 0x04050502    ; 033e0: v_lshl_add_u32 v1, v2, 2, v1
    dd 0xbf880f9f    ; 033e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd83cacaa, 0x00040301    ; 033ec: ds_store_2addr_stride64_b32 v1, v3, v4 offset0:170 offset1:172
    dd 0xd8286200, 0x00000506    ; 033f4: ds_or_b32 v6, v5 offset:25088
    dd 0x8c7e337e    ; 033fc: s_or_b32 exec_lo, exec_lo, s51
    dd 0xbfc60000    ; 03400: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03404: s_barrier_signal -1
    dd 0xbf94ffff    ; 03408: s_barrier_wait 0xffff
    dd 0xbe812006    ; 0340c: s_and_saveexec_b32 s1, s6
    dd 0xbfa5001f    ; 03410: s_cbranch_execz 31
    dd 0xbf88ff83    ; 03414: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350001, 0x0401fe36, 0x00000060    ; 03418: v_mad_u32 v1, s54, 0x60, v0
    dd 0x30040084    ; 03424: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xbf880f9f    ; 03428: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x02000002    ; 0342c: ds_load_b128 v[2:5], v2 offset:25088
    dd 0xbfc60000    ; 03434: s_wait_dscnt 0x0
    dd 0xd71e0002, 0x02010102    ; 03438: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e0003, 0x02010103    ; 03440: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e0004, 0x02010104    ; 03448: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd71e0005, 0x02010105    ; 03450: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbf88ff83    ; 03458: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870113    ; 0345c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x04091103    ; 03460: v_lshl_or_b32 v2, v3, 8, v2
    dd 0xcf451090, 0x00040098, 0x04000503    ; 03468: v_dual_lshlrev_b32 v3, 16, v4 :: v_dual_lshlrev_b32 v4, 24, v5
    dd 0xbf870001    ; 03474: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580002, 0x04120702    ; 03478: v_or3_b32 v2, v2, v3, v4
    dd 0xbf880f9f    ; 03480: s_wait_alu depctr_va_vdst(0)
    dd 0xee068034, 0x01090000, 0x00000001    ; 03484: global_store_b32 v1, v2, s[52:53] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 03490: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 03494: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96028655    ; 03498: s_mul_i32 s2, s85, 6
    dd 0xbf870009    ; 0349c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020002    ; 034a0: v_cmp_le_i32_e64 s1, s2, v0
    dd 0xd4440002, 0x02020002    ; 034a8: v_cmp_gt_i32_e64 s2, s2, v0
    dd 0xbe832002    ; 034b0: s_and_saveexec_b32 s3, s2
    dd 0xbfa50045    ; 034b4: s_cbranch_execz 69
    dd 0xbf88ff83    ; 034b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160200ab    ; 034bc: v_mul_u32_u24_e32 v1, 43, v0
    dd 0xbf870091    ; 034c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020288    ; 034c4: v_lshrrev_b32_e32 v1, 8, v1
    dd 0xd60a0002, 0x04018d01    ; 034c8: v_mad_i32_i24 v2, v1, -6, v0
    dd 0x300c0285    ; 034d0: v_lshlrev_b32_e32 v6, 5, v1
    dd 0xbf870001    ; 034d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd646000a, 0x04190502    ; 034d8: v_lshl_add_u32 v10, v2, 2, v6
    dd 0xbf880f9f    ; 034e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfcaa00, 0x02000006    ; 034e4: ds_load_b128 v[2:5], v6 offset:43520
    dd 0xbf88ff83    ; 034ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfcaa10, 0x06000006    ; 034f0: ds_load_b128 v[6:9], v6 offset:43536
    dd 0xbfc60000    ; 034f8: s_wait_dscnt 0x0
    dd 0xd8e0acaa, 0x0800000a    ; 034fc: ds_load_2addr_stride64_b32 v[8:9], v10 offset0:170 offset1:172
    dd 0xbfc60000    ; 03504: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 03508: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf111080, 0x00020082, 0x0a000902    ; 0350c: v_dual_add_f32 v2, 0, v2 :: v_dual_lshlrev_b32 v10, 2, v9
    dd 0xbf8700c1    ; 03518: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xc9100503, 0x03020109    ; 0351c: v_dual_add_f32 v3, v3, v2 :: v_dual_mov_b32 v2, v9
    dd 0xbf880f9f    ; 03524: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x0900000a    ; 03528: ds_load_b32 v9, v10 offset:25088
    dd 0x06060704    ; 03530: v_add_f32_e32 v3, v4, v3
    dd 0x06060705    ; 03534: v_add_f32_e32 v3, v5, v3
    dd 0xbf870091    ; 03538: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 0353c: v_add_f32_e32 v3, v6, v3
    dd 0x06060707    ; 03540: v_add_f32_e32 v3, v7, v3
    dd 0xbfc60000    ; 03544: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050109    ; 03548: v_bfe_u32 v1, v9, 0, v1
    dd 0xbf870112    ; 03550: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060606ff, 0x1e3ce508    ; 03554: v_add_f32_e32 v3, 0x1e3ce508, v3
    dd 0xd71e0001, 0x02010101    ; 0355c: v_bcnt_u32_b32 v1, v1, 0
    dd 0xbf870122    ; 03564: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c04, 0x04220703    ; 03568: v_div_scale_f32 v4, null, v3, v3, v8
    dd 0xd6fc6a05, 0x04220708    ; 03570: v_div_scale_f32 v5, vcc_lo, v8, v3, v8
    dd 0x7e0c5504    ; 03578: v_rcp_f32_e32 v6, v4
    dd 0x7e000000    ; 0357c: v_nop
    dd 0xbf870095    ; 03580: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x23ca0d04    ; 03584: v_fma_f32 v7, -v4, v6, 1.0
    dd 0x560c0d07    ; 0358c: v_fmac_f32_e32 v6, v7, v6
    dd 0xbf870091    ; 03590: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100e0d05    ; 03594: v_mul_f32_e32 v7, v5, v6
    dd 0xd6130009, 0x24160f04    ; 03598: v_fma_f32 v9, -v4, v7, v5
    dd 0xbf870091    ; 035a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560e0d09    ; 035a4: v_fmac_f32_e32 v7, v9, v6
    dd 0xd6130004, 0x24160f04    ; 035a8: v_fma_f32 v4, -v4, v7, v5
    dd 0xbf870091    ; 035b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370004, 0x041e0d04    ; 035b4: v_div_fmas_f32 v4, v4, v6, v7
    dd 0xd6270003, 0x04220704    ; 035bc: v_div_fixup_f32 v3, v4, v3, v8
    dd 0xbf870001    ; 035c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x101e0667    ; 035c8: v_mul_f32_e32 v15, s103, v3
    dd 0x8c7e037e    ; 035cc: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 035d0: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 035d4: s_barrier_signal -1
    dd 0x7e060500    ; 035d8: v_readfirstlane_b32 s3, v0
    dd 0xbf089f03    ; 035dc: s_cmp_gt_u32 s3, 31
    dd 0xbf94ffff    ; 035e0: s_barrier_wait 0xffff
    dd 0xbfa20681    ; 035e4: s_cbranch_scc1 1665
    dd 0x81048f60    ; 035e8: s_add_co_i32 s4, s96, 15
    dd 0xbf870499    ; 035ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x86039f04    ; 035f0: s_ashr_i32 s3, s4, 31
    dd 0x85039c03    ; 035f4: s_lshr_b32 s3, s3, 28
    dd 0xbf8704c9    ; 035f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0x81040304    ; 035fc: s_add_co_i32 s4, s4, s3
    dd 0xbf049160    ; 03600: s_cmp_lt_i32 s96, 17
    dd 0x980380c1    ; 03604: s_cselect_b32 s3, -1, 0
    dd 0x8d05c100    ; 03608: s_xor_b32 s5, s0, -1
    dd 0x8c030305    ; 0360c: s_or_b32 s3, s5, s3
    dd 0xbf870499    ; 03610: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe852003    ; 03614: s_and_saveexec_b32 s5, s3
    dd 0x8d03057e    ; 03618: s_xor_b32 s3, exec_lo, s5
    dd 0xbfa50005    ; 0361c: s_cbranch_execz 5
    dd 0xbfc10000    ; 03620: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 03624: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 03630: s_wait_loadcnt 0x0
    dd 0xbe832203    ; 03634: s_or_saveexec_b32 s3, s3
    dd 0x862d8404    ; 03638: s_ashr_i32 s45, s4, 4
    dd 0x8d7e037e    ; 0363c: s_xor_b32 exec_lo, exec_lo, s3
    dd 0xbfa50029    ; 03640: s_cbranch_execz 41
    dd 0xbf88ff83    ; 03644: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 03648: v_mov_b32_e32 v3, 0
    dd 0x8704c12d    ; 0364c: s_lshl1_add_u32 s4, s45, -1
    dd 0x8105c12d    ; 03650: s_add_co_i32 s5, s45, -1
    dd 0x7e080204    ; 03654: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 03658: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc058, 0x02180004, 0x00000003    ; 0365c: global_atomic_inc_u32 v4, v3, v4, s[88:89] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 03668: s_wait_loadcnt 0x0
    dd 0x7c9a0805    ; 0366c: v_cmp_ne_u32_e32 vcc_lo, s5, v4
    dd 0xbfc50000    ; 03670: s_wait_xcnt 0x0
    dd 0xbe85206a    ; 03674: s_and_saveexec_b32 s5, vcc_lo
    dd 0xbfa50010    ; 03678: s_cbranch_execz 16
    dd 0xbf880f83    ; 0367c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee050058, 0x00080004, 0x00000003    ; 03680: global_load_b32 v4, v3, s[88:89] scope:SCOPE_DEV
    dd 0xbfc00000    ; 0368c: s_wait_loadcnt 0x0
    dd 0x7c96082d    ; 03690: v_cmp_le_u32_e32 vcc_lo, s45, v4
    dd 0xbfa40009    ; 03694: s_cbranch_vccnz 9
    dd 0x7e080280    ; 03698: v_mov_b32_e32 v4, 0
    dd 0xbf830000    ; 0369c: s_sleep 0
    dd 0xbf880f9f    ; 036a0: s_wait_alu depctr_va_vdst(0)
    dd 0xee050058, 0x00080005, 0x00000004    ; 036a4: global_load_b32 v5, v4, s[88:89] scope:SCOPE_DEV
    dd 0xbfc00000    ; 036b0: s_wait_loadcnt 0x0
    dd 0x7c980a2d    ; 036b4: v_cmp_gt_u32_e32 vcc_lo, s45, v5
    dd 0xbfa4fff8    ; 036b8: s_cbranch_vccnz 65528
    dd 0x8c7e057e    ; 036bc: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc10000    ; 036c0: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 036c4: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 036d0: s_wait_loadcnt 0x0
    dd 0x7e080204    ; 036d4: v_mov_b32_e32 v4, s4
    dd 0xbf880f9f    ; 036d8: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc058, 0x02080000, 0x00000003    ; 036dc: global_atomic_inc_u32 v3, v4, s[88:89] scope:SCOPE_DEV
    dd 0xbfc50000    ; 036e8: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 036ec: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf88ff83    ; 036f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x16060083    ; 036f4: v_mul_u32_u24_e32 v3, 3, v0
    dd 0x7e4e0280    ; 036f8: v_mov_b32_e32 v39, 0
    dd 0xbf02ff60, 0x000000c0    ; 036fc: s_cmp_gt_i32 s96, 0xc0
    dd 0xbf870092    ; 03704: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x304c0682    ; 03708: v_lshlrev_b32_e32 v38, 2, v3
    dd 0x50484c34    ; 0370c: v_add_nc_u64_e32 v[36:37], s[52:53], v[38:39]
    dd 0xbf880f9f    ; 03710: s_wait_alu depctr_va_vdst(0)
    dd 0xbf85000b    ; 03714: s_clause 0xb
    dd 0xee054034, 0x00000014, 0x00000426    ; 03718: global_load_b64 v[20:21], v38, s[52:53] offset:4
    dd 0xee054034, 0x00000016, 0x00018426    ; 03724: global_load_b64 v[22:23], v38, s[52:53] offset:388
    dd 0xee054034, 0x00000018, 0x00030426    ; 03730: global_load_b64 v[24:25], v38, s[52:53] offset:772
    dd 0xee054034, 0x0000001a, 0x00048426    ; 0373c: global_load_b64 v[26:27], v38, s[52:53] offset:1156
    dd 0xee054034, 0x0000001c, 0x00060426    ; 03748: global_load_b64 v[28:29], v38, s[52:53] offset:1540
    dd 0xee054034, 0x0000001e, 0x00078426    ; 03754: global_load_b64 v[30:31], v38, s[52:53] offset:1924
    dd 0xee054034, 0x00000020, 0x00090426    ; 03760: global_load_b64 v[32:33], v38, s[52:53] offset:2308
    dd 0xee054034, 0x00000022, 0x000a8426    ; 0376c: global_load_b64 v[34:35], v38, s[52:53] offset:2692
    dd 0xee058034, 0x00000004, 0x000c0026    ; 03778: global_load_b96 v[4:6], v38, s[52:53] offset:3072
    dd 0xee058034, 0x00000008, 0x000d8026    ; 03784: global_load_b96 v[8:10], v38, s[52:53] offset:3456
    dd 0xee058034, 0x0000000c, 0x000f0026    ; 03790: global_load_b96 v[12:14], v38, s[52:53] offset:3840
    dd 0xee058034, 0x00000010, 0x00108026    ; 0379c: global_load_b96 v[16:18], v38, s[52:53] offset:4224
    dd 0xbfa1039d    ; 037a8: s_cbranch_scc0 925
    dd 0xbf88ff83    ; 037ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850012    ; 037b0: s_clause 0x12
    dd 0xee05807c, 0x00000026, 0x00120024    ; 037b4: global_load_b96 v[38:40], v[36:37], off offset:4608
    dd 0xee05807c, 0x0000002a, 0x00138024    ; 037c0: global_load_b96 v[42:44], v[36:37], off offset:4992
    dd 0xee05807c, 0x0000002e, 0x00150024    ; 037cc: global_load_b96 v[46:48], v[36:37], off offset:5376
    dd 0xee05807c, 0x00000032, 0x00168024    ; 037d8: global_load_b96 v[50:52], v[36:37], off offset:5760
    dd 0xee05807c, 0x00000036, 0x00180024    ; 037e4: global_load_b96 v[54:56], v[36:37], off offset:6144
    dd 0xee05807c, 0x0000003a, 0x00198024    ; 037f0: global_load_b96 v[58:60], v[36:37], off offset:6528
    dd 0xee05807c, 0x0000003e, 0x001b0024    ; 037fc: global_load_b96 v[62:64], v[36:37], off offset:6912
    dd 0xee05807c, 0x00000042, 0x001c8024    ; 03808: global_load_b96 v[66:68], v[36:37], off offset:7296
    dd 0xee05807c, 0x00000046, 0x001e0024    ; 03814: global_load_b96 v[70:72], v[36:37], off offset:7680
    dd 0xee05807c, 0x0000004a, 0x001f8024    ; 03820: global_load_b96 v[74:76], v[36:37], off offset:8064
    dd 0xee05807c, 0x0000004e, 0x00210024    ; 0382c: global_load_b96 v[78:80], v[36:37], off offset:8448
    dd 0xee05807c, 0x00000052, 0x00228024    ; 03838: global_load_b96 v[82:84], v[36:37], off offset:8832
    dd 0xee05007c, 0x00000003, 0x000a8024    ; 03844: global_load_b32 v3, v[36:37], off offset:2688
    dd 0xee05007c, 0x00000007, 0x00090024    ; 03850: global_load_b32 v7, v[36:37], off offset:2304
    dd 0xee05007c, 0x0000000b, 0x00078024    ; 0385c: global_load_b32 v11, v[36:37], off offset:1920
    dd 0xee05007c, 0x00000013, 0x00060024    ; 03868: global_load_b32 v19, v[36:37], off offset:1536
    dd 0xee05007c, 0x00000029, 0x00048024    ; 03874: global_load_b32 v41, v[36:37], off offset:1152
    dd 0xee05007c, 0x0000002d, 0x00030024    ; 03880: global_load_b32 v45, v[36:37], off offset:768
    dd 0xee05007c, 0x00000031, 0x00018024    ; 0388c: global_load_b32 v49, v[36:37], off offset:384
    dd 0x7c92008f    ; 03898: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0x306a0083    ; 0389c: v_lshlrev_b32_e32 v53, 3, v0
    dd 0xee05007c, 0x00000039, 0x00000024    ; 038a0: global_load_b32 v57, v[36:37], off
    dd 0x842b2dc1    ; 038ac: s_lshl_b32 s43, -1, s45
    dd 0x842336c1    ; 038b0: s_lshl_b32 s35, -1, s54
    dd 0xbeae0080    ; 038b4: s_mov_b32 s46, 0
    dd 0x4a7a6aff, 0x0000a800    ; 038b8: v_add_nc_u32_e32 v61, 0xa800, v53
    dd 0x4a826aff, 0x0000b000    ; 038c0: v_add_nc_u32_e32 v65, 0xb000, v53
    dd 0x4a8a6aff, 0x0000b800    ; 038c8: v_add_nc_u32_e32 v69, 0xb800, v53
    dd 0xbeac0080    ; 038d0: s_mov_b32 s44, 0
    dd 0xbf0c8723    ; 038d4: s_bitcmp0_b32 s35, 7
    dd 0x980380c1    ; 038d8: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8623    ; 038dc: s_bitcmp0_b32 s35, 6
    dd 0xbfc00018    ; 038e0: s_wait_loadcnt 0x18
    dd 0xcf249080, 0x03220080, 0x49032335    ; 038e4: v_dual_cndmask_b32 v53, 0, v34, s3 :: v_dual_cndmask_b32 v73, 0, v35, s3
    dd 0x980480c1    ; 038f0: s_cselect_b32 s4, -1, 0
    dd 0xbf0c8523    ; 038f4: s_bitcmp0_b32 s35, 5
    dd 0xcf249080, 0x04200080, 0x5104214d    ; 038f8: v_dual_cndmask_b32 v77, 0, v32, s4 :: v_dual_cndmask_b32 v81, 0, v33, s4
    dd 0x980580c1    ; 03904: s_cselect_b32 s5, -1, 0
    dd 0xbf0c8423    ; 03908: s_bitcmp0_b32 s35, 4
    dd 0xcf249080, 0x051e0080, 0x56051f55    ; 0390c: v_dual_cndmask_b32 v85, 0, v30, s5 :: v_dual_cndmask_b32 v86, 0, v31, s5
    dd 0x980680c1    ; 03918: s_cselect_b32 s6, -1, 0
    dd 0xbf0c8323    ; 0391c: s_bitcmp0_b32 s35, 3
    dd 0xcf249080, 0x061c0080, 0x58061d57    ; 03920: v_dual_cndmask_b32 v87, 0, v28, s6 :: v_dual_cndmask_b32 v88, 0, v29, s6
    dd 0x980780c1    ; 0392c: s_cselect_b32 s7, -1, 0
    dd 0xbf0c8223    ; 03930: s_bitcmp0_b32 s35, 2
    dd 0xcf249080, 0x071a0080, 0x5a071b59    ; 03934: v_dual_cndmask_b32 v89, 0, v26, s7 :: v_dual_cndmask_b32 v90, 0, v27, s7
    dd 0x980880c1    ; 03940: s_cselect_b32 s8, -1, 0
    dd 0xbf0c8123    ; 03944: s_bitcmp0_b32 s35, 1
    dd 0xcf249080, 0x08180080, 0x5c08195b    ; 03948: v_dual_cndmask_b32 v91, 0, v24, s8 :: v_dual_cndmask_b32 v92, 0, v25, s8
    dd 0x980980c1    ; 03954: s_cselect_b32 s9, -1, 0
    dd 0xbf0c8023    ; 03958: s_bitcmp0_b32 s35, 0
    dd 0xcf249080, 0x09160080, 0x5e09175d    ; 0395c: v_dual_cndmask_b32 v93, 0, v22, s9 :: v_dual_cndmask_b32 v94, 0, v23, s9
    dd 0x980a80c1    ; 03968: s_cselect_b32 s10, -1, 0
    dd 0xbf0c872b    ; 0396c: s_bitcmp0_b32 s43, 7
    dd 0xcf249080, 0x0a140080, 0x600a155f    ; 03970: v_dual_cndmask_b32 v95, 0, v20, s10 :: v_dual_cndmask_b32 v96, 0, v21, s10
    dd 0x980b80c1    ; 0397c: s_cselect_b32 s11, -1, 0
    dd 0xbf0c862b    ; 03980: s_bitcmp0_b32 s43, 6
    dd 0xcf249080, 0x0b220080, 0x620b2361    ; 03984: v_dual_cndmask_b32 v97, 0, v34, s11 :: v_dual_cndmask_b32 v98, 0, v35, s11
    dd 0xbf870142    ; 03990: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf41015d, 0x005f015e, 0x5e00605d    ; 03994: v_dual_add_nc_u32 v93, v93, v95 :: v_dual_add_nc_u32 v94, v94, v96
    dd 0x980c80c1    ; 039a0: s_cselect_b32 s12, -1, 0
    dd 0xbf0c852b    ; 039a4: s_bitcmp0_b32 s43, 5
    dd 0xcf249080, 0x0c200080, 0x600c215f    ; 039a8: v_dual_cndmask_b32 v95, 0, v32, s12 :: v_dual_cndmask_b32 v96, 0, v33, s12
    dd 0xd6550059, 0x0566b75d    ; 039b4: v_add3_u32 v89, v93, v91, v89
    dd 0xd655005a, 0x056ab95e    ; 039bc: v_add3_u32 v90, v94, v92, v90
    dd 0x980d80c1    ; 039c4: s_cselect_b32 s13, -1, 0
    dd 0xbf0c842b    ; 039c8: s_bitcmp0_b32 s43, 4
    dd 0xcf249080, 0x0d1e0080, 0x5c0d1f5b    ; 039cc: v_dual_cndmask_b32 v91, 0, v30, s13 :: v_dual_cndmask_b32 v92, 0, v31, s13
    dd 0xd6550055, 0x0556af59    ; 039d8: v_add3_u32 v85, v89, v87, v85
    dd 0xd6550056, 0x055ab15a    ; 039e0: v_add3_u32 v86, v90, v88, v86
    dd 0x980e80c1    ; 039e8: s_cselect_b32 s14, -1, 0
    dd 0xbf0c832b    ; 039ec: s_bitcmp0_b32 s43, 3
    dd 0xcf249080, 0x0e1c0080, 0x580e1d57    ; 039f0: v_dual_cndmask_b32 v87, 0, v28, s14 :: v_dual_cndmask_b32 v88, 0, v29, s14
    dd 0xd6550035, 0x04d69b55    ; 039fc: v_add3_u32 v53, v85, v77, v53
    dd 0xd6550049, 0x0526a356    ; 03a04: v_add3_u32 v73, v86, v81, v73
    dd 0x980f80c1    ; 03a0c: s_cselect_b32 s15, -1, 0
    dd 0xbf0c822b    ; 03a10: s_bitcmp0_b32 s43, 2
    dd 0xcf249080, 0x0f1a0080, 0x510f1b4d    ; 03a14: v_dual_cndmask_b32 v77, 0, v26, s15 :: v_dual_cndmask_b32 v81, 0, v27, s15
    dd 0x36aa6aff, 0x00ff00ff    ; 03a20: v_and_b32_e32 v85, 0xff00ff, v53
    dd 0x326a6a88    ; 03a28: v_lshrrev_b32_e32 v53, 8, v53
    dd 0x36ac92ff, 0x00ff00ff    ; 03a2c: v_and_b32_e32 v86, 0xff00ff, v73
    dd 0x32929288    ; 03a34: v_lshrrev_b32_e32 v73, 8, v73
    dd 0x981080c1    ; 03a38: s_cselect_b32 s16, -1, 0
    dd 0xbf0c812b    ; 03a3c: s_bitcmp0_b32 s43, 1
    dd 0xcf249080, 0x10180080, 0x5a101959    ; 03a40: v_dual_cndmask_b32 v89, 0, v24, s16 :: v_dual_cndmask_b32 v90, 0, v25, s16
    dd 0x366a6aff, 0x00ff00ff    ; 03a4c: v_and_b32_e32 v53, 0xff00ff, v53
    dd 0x369292ff, 0x00ff00ff    ; 03a54: v_and_b32_e32 v73, 0xff00ff, v73
    dd 0x981180c1    ; 03a5c: s_cselect_b32 s17, -1, 0
    dd 0xbf0c802b    ; 03a60: s_bitcmp0_b32 s43, 0
    dd 0xcf249080, 0x11160080, 0x5e11175d    ; 03a64: v_dual_cndmask_b32 v93, 0, v22, s17 :: v_dual_cndmask_b32 v94, 0, v23, s17
    dd 0x981280c1    ; 03a70: s_cselect_b32 s18, -1, 0
    dd 0xbf0c8f23    ; 03a74: s_bitcmp0_b32 s35, 15
    dd 0xcf249080, 0x12140080, 0x64121563    ; 03a78: v_dual_cndmask_b32 v99, 0, v20, s18 :: v_dual_cndmask_b32 v100, 0, v21, s18
    dd 0x981380c1    ; 03a84: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8e23    ; 03a88: s_bitcmp0_b32 s35, 14
    dd 0xbf8700b1    ; 03a8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf41015d, 0x0063015e, 0x5e00645d    ; 03a90: v_dual_add_nc_u32 v93, v93, v99 :: v_dual_add_nc_u32 v94, v94, v100
    dd 0x981480c1    ; 03a9c: s_cselect_b32 s20, -1, 0
    dd 0xbf0c8d23    ; 03aa0: s_bitcmp0_b32 s35, 13
    dd 0xd655004d, 0x0536b35d    ; 03aa4: v_add3_u32 v77, v93, v89, v77
    dd 0xbf870132    ; 03aac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6550051, 0x0546b55e    ; 03ab0: v_add3_u32 v81, v94, v90, v81
    dd 0x981580c1    ; 03ab8: s_cselect_b32 s21, -1, 0
    dd 0xbf0c8c23    ; 03abc: s_bitcmp0_b32 s35, 12
    dd 0xd655004d, 0x056eaf4d    ; 03ac0: v_add3_u32 v77, v77, v87, v91
    dd 0xbf870132    ; 03ac8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6550051, 0x0572b151    ; 03acc: v_add3_u32 v81, v81, v88, v92
    dd 0x981680c1    ; 03ad4: s_cselect_b32 s22, -1, 0
    dd 0xbf0c8b23    ; 03ad8: s_bitcmp0_b32 s35, 11
    dd 0xd655004d, 0x0586bf4d    ; 03adc: v_add3_u32 v77, v77, v95, v97
    dd 0xbf870002    ; 03ae4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550051, 0x058ac151    ; 03ae8: v_add3_u32 v81, v81, v96, v98
    dd 0x981780c1    ; 03af0: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8a23    ; 03af4: s_bitcmp0_b32 s35, 10
    dd 0xbfc00014    ; 03af8: s_wait_loadcnt 0x14
    dd 0xcf249080, 0x17100080, 0x58171157    ; 03afc: v_dual_cndmask_b32 v87, 0, v16, s23 :: v_dual_cndmask_b32 v88, 0, v17, s23
    dd 0xbe9800ff, 0x00ff00ff    ; 03b08: s_mov_b32 s24, 0xff00ff
    dd 0xbf870009    ; 03b10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x17120018, 0x5a404d59    ; 03b14: v_dual_cndmask_b32 v89, 0, v18, s23 :: v_dual_bitop2_b32 v90, s24, v77 bitop3:0x40
    dd 0x329a9a88    ; 03b20: v_lshrrev_b32_e32 v77, 8, v77
    dd 0x36b6a2ff, 0x00ff00ff    ; 03b24: v_and_b32_e32 v91, 0xff00ff, v81
    dd 0x32a2a288    ; 03b2c: v_lshrrev_b32_e32 v81, 8, v81
    dd 0x981780c1    ; 03b30: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8923    ; 03b34: s_bitcmp0_b32 s35, 9
    dd 0xcf249080, 0x170c0080, 0x5d170d5c    ; 03b38: v_dual_cndmask_b32 v92, 0, v12, s23 :: v_dual_cndmask_b32 v93, 0, v13, s23
    dd 0xbe9800ff, 0x00ff00ff    ; 03b44: s_mov_b32 s24, 0xff00ff
    dd 0xbf870009    ; 03b4c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x170e0018, 0x4d404d5e    ; 03b50: v_dual_cndmask_b32 v94, 0, v14, s23 :: v_dual_bitop2_b32 v77, s24, v77 bitop3:0x40
    dd 0x36a2a2ff, 0x00ff00ff    ; 03b5c: v_and_b32_e32 v81, 0xff00ff, v81
    dd 0x981780c1    ; 03b64: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8823    ; 03b68: s_bitcmp0_b32 s35, 8
    dd 0xcf249080, 0x17080080, 0x6017095f    ; 03b6c: v_dual_cndmask_b32 v95, 0, v8, s23 :: v_dual_cndmask_b32 v96, 0, v9, s23
    dd 0xd5010061, 0x005e1480    ; 03b78: v_cndmask_b32_e64 v97, 0, v10, s23
    dd 0x981780c1    ; 03b80: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8f2b    ; 03b84: s_bitcmp0_b32 s43, 15
    dd 0xcf249080, 0x17040080, 0x63170562    ; 03b88: v_dual_cndmask_b32 v98, 0, v4, s23 :: v_dual_cndmask_b32 v99, 0, v5, s23
    dd 0xd5010064, 0x005e0c80    ; 03b94: v_cndmask_b32_e64 v100, 0, v6, s23
    dd 0x981780c1    ; 03b9c: s_cselect_b32 s23, -1, 0
    dd 0xbf0c8e2b    ; 03ba0: s_bitcmp0_b32 s43, 14
    dd 0xbf870112    ; 03ba4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41015f, 0x00620160, 0x6000635f    ; 03ba8: v_dual_add_nc_u32 v95, v95, v98 :: v_dual_add_nc_u32 v96, v96, v99
    dd 0x4ac2c961    ; 03bb4: v_add_nc_u32_e32 v97, v97, v100
    dd 0x981880c1    ; 03bb8: s_cselect_b32 s24, -1, 0
    dd 0xbf0c8d2b    ; 03bbc: s_bitcmp0_b32 s43, 13
    dd 0xbf870002    ; 03bc0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550057, 0x055eb95f    ; 03bc4: v_add3_u32 v87, v95, v92, v87
    dd 0xd6550058, 0x0562bb60    ; 03bcc: v_add3_u32 v88, v96, v93, v88
    dd 0xd6550059, 0x0566bd61    ; 03bd4: v_add3_u32 v89, v97, v94, v89
    dd 0x981980c1    ; 03bdc: s_cselect_b32 s25, -1, 0
    dd 0xbf0c8c2b    ; 03be0: s_bitcmp0_b32 s43, 12
    dd 0x981a80c1    ; 03be4: s_cselect_b32 s26, -1, 0
    dd 0xbf0c8b2b    ; 03be8: s_bitcmp0_b32 s43, 11
    dd 0x981b80c1    ; 03bec: s_cselect_b32 s27, -1, 0
    dd 0xbf0c8a2b    ; 03bf0: s_bitcmp0_b32 s43, 10
    dd 0xcf249080, 0x1b100080, 0x5d1b115c    ; 03bf4: v_dual_cndmask_b32 v92, 0, v16, s27 :: v_dual_cndmask_b32 v93, 0, v17, s27
    dd 0xd501005e, 0x006e2480    ; 03c00: v_cndmask_b32_e64 v94, 0, v18, s27
    dd 0x981b80c1    ; 03c08: s_cselect_b32 s27, -1, 0
    dd 0xbf0c892b    ; 03c0c: s_bitcmp0_b32 s43, 9
    dd 0xcf249080, 0x1b0c0080, 0x601b0d5f    ; 03c10: v_dual_cndmask_b32 v95, 0, v12, s27 :: v_dual_cndmask_b32 v96, 0, v13, s27
    dd 0xd5010061, 0x006e1c80    ; 03c1c: v_cndmask_b32_e64 v97, 0, v14, s27
    dd 0x981b80c1    ; 03c24: s_cselect_b32 s27, -1, 0
    dd 0xbf0c882b    ; 03c28: s_bitcmp0_b32 s43, 8
    dd 0xcf249080, 0x1b080080, 0x631b0962    ; 03c2c: v_dual_cndmask_b32 v98, 0, v8, s27 :: v_dual_cndmask_b32 v99, 0, v9, s27
    dd 0xd5010064, 0x006e1480    ; 03c38: v_cndmask_b32_e64 v100, 0, v10, s27
    dd 0x981b80c1    ; 03c40: s_cselect_b32 s27, -1, 0
    dd 0xbf0c9723    ; 03c44: s_bitcmp0_b32 s35, 23
    dd 0xcf249080, 0x1b040080, 0x661b0565    ; 03c48: v_dual_cndmask_b32 v101, 0, v4, s27 :: v_dual_cndmask_b32 v102, 0, v5, s27
    dd 0xd5010067, 0x006e0c80    ; 03c54: v_cndmask_b32_e64 v103, 0, v6, s27
    dd 0x981b80c1    ; 03c5c: s_cselect_b32 s27, -1, 0
    dd 0xbf0c9623    ; 03c60: s_bitcmp0_b32 s35, 22
    dd 0xbf870112    ; 03c64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf410162, 0x00650163, 0x63006662    ; 03c68: v_dual_add_nc_u32 v98, v98, v101 :: v_dual_add_nc_u32 v99, v99, v102
    dd 0x4ac8cf64    ; 03c74: v_add_nc_u32_e32 v100, v100, v103
    dd 0x981c80c1    ; 03c78: s_cselect_b32 s28, -1, 0
    dd 0xbf0c9523    ; 03c7c: s_bitcmp0_b32 s35, 21
    dd 0xbf870002    ; 03c80: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655005c, 0x0572bf62    ; 03c84: v_add3_u32 v92, v98, v95, v92
    dd 0xd655005d, 0x0576c163    ; 03c8c: v_add3_u32 v93, v99, v96, v93
    dd 0xd655005e, 0x057ac364    ; 03c94: v_add3_u32 v94, v100, v97, v94
    dd 0x981d80c1    ; 03c9c: s_cselect_b32 s29, -1, 0
    dd 0xbf0c9423    ; 03ca0: s_bitcmp0_b32 s35, 20
    dd 0x981e80c1    ; 03ca4: s_cselect_b32 s30, -1, 0
    dd 0xbf0c9323    ; 03ca8: s_bitcmp0_b32 s35, 19
    dd 0x981f80c1    ; 03cac: s_cselect_b32 s31, -1, 0
    dd 0xbf0c9223    ; 03cb0: s_bitcmp0_b32 s35, 18
    dd 0x982180c1    ; 03cb4: s_cselect_b32 s33, -1, 0
    dd 0xbf0c9123    ; 03cb8: s_bitcmp0_b32 s35, 17
    dd 0x982280c1    ; 03cbc: s_cselect_b32 s34, -1, 0
    dd 0xbf0c9023    ; 03cc0: s_bitcmp0_b32 s35, 16
    dd 0x982380c1    ; 03cc4: s_cselect_b32 s35, -1, 0
    dd 0xbf0c972b    ; 03cc8: s_bitcmp0_b32 s43, 23
    dd 0x982480c1    ; 03ccc: s_cselect_b32 s36, -1, 0
    dd 0xbf0c962b    ; 03cd0: s_bitcmp0_b32 s43, 22
    dd 0x982580c1    ; 03cd4: s_cselect_b32 s37, -1, 0
    dd 0xbf0c952b    ; 03cd8: s_bitcmp0_b32 s43, 21
    dd 0x982680c1    ; 03cdc: s_cselect_b32 s38, -1, 0
    dd 0xbf0c942b    ; 03ce0: s_bitcmp0_b32 s43, 20
    dd 0x982780c1    ; 03ce4: s_cselect_b32 s39, -1, 0
    dd 0xbf0c932b    ; 03ce8: s_bitcmp0_b32 s43, 19
    dd 0x982880c1    ; 03cec: s_cselect_b32 s40, -1, 0
    dd 0xbf0c922b    ; 03cf0: s_bitcmp0_b32 s43, 18
    dd 0x982980c1    ; 03cf4: s_cselect_b32 s41, -1, 0
    dd 0xbf0c912b    ; 03cf8: s_bitcmp0_b32 s43, 17
    dd 0x982a80c1    ; 03cfc: s_cselect_b32 s42, -1, 0
    dd 0xbf0c902b    ; 03d00: s_bitcmp0_b32 s43, 16
    dd 0x982b80c1    ; 03d04: s_cselect_b32 s43, -1, 0
    dd 0xbfc00013    ; 03d08: s_wait_loadcnt 0x13
    dd 0xd501005f, 0x005a4c80    ; 03d0c: v_cndmask_b32_e64 v95, 0, v38, s22
    dd 0xbfc00012    ; 03d14: s_wait_loadcnt 0x12
    dd 0xd5010060, 0x00565480    ; 03d18: v_cndmask_b32_e64 v96, 0, v42, s21
    dd 0xbfc00011    ; 03d20: s_wait_loadcnt 0x11
    dd 0xd5010061, 0x00525c80    ; 03d24: v_cndmask_b32_e64 v97, 0, v46, s20
    dd 0xbfc00010    ; 03d2c: s_wait_loadcnt 0x10
    dd 0xcf249080, 0x13320080, 0x32173262    ; 03d30: v_dual_cndmask_b32 v98, 0, v50, s19 :: v_dual_cndmask_b32 v50, 0, v50, s23
    dd 0xd501002e, 0x00625c80    ; 03d3c: v_cndmask_b32_e64 v46, 0, v46, s24
    dd 0xd501002a, 0x00665480    ; 03d44: v_cndmask_b32_e64 v42, 0, v42, s25
    dd 0xd5010026, 0x006a4c80    ; 03d4c: v_cndmask_b32_e64 v38, 0, v38, s26
    dd 0xbfc0000b    ; 03d54: s_wait_loadcnt 0xb
    dd 0xd5010063, 0x007a8c80    ; 03d58: v_cndmask_b32_e64 v99, 0, v70, s30
    dd 0xbfc0000a    ; 03d60: s_wait_loadcnt 0xa
    dd 0xd5010064, 0x00769480    ; 03d64: v_cndmask_b32_e64 v100, 0, v74, s29
    dd 0xbfc00009    ; 03d6c: s_wait_loadcnt 0x9
    dd 0xd5010065, 0x00729c80    ; 03d70: v_cndmask_b32_e64 v101, 0, v78, s28
    dd 0xbfc00007    ; 03d78: s_wait_loadcnt 0x7
    dd 0xcf249080, 0x1b520080, 0x67030366    ; 03d7c: v_dual_cndmask_b32 v102, 0, v82, s27 :: v_dual_cndmask_b32 v103, 0, v3, s3
    dd 0xbfc00006    ; 03d88: s_wait_loadcnt 0x6
    dd 0xd5010068, 0x00120e80    ; 03d8c: v_cndmask_b32_e64 v104, 0, v7, s4
    dd 0xbfc00005    ; 03d94: s_wait_loadcnt 0x5
    dd 0xd5010069, 0x00161680    ; 03d98: v_cndmask_b32_e64 v105, 0, v11, s5
    dd 0xbfc00003    ; 03da0: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x06130080, 0x6b07296a    ; 03da4: v_dual_cndmask_b32 v106, 0, v19, s6 :: v_dual_cndmask_b32 v107, 0, v41, s7
    dd 0xbfc00002    ; 03db0: s_wait_loadcnt 0x2
    dd 0xd501006c, 0x00225a80    ; 03db4: v_cndmask_b32_e64 v108, 0, v45, s8
    dd 0xbfc00001    ; 03dbc: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x09310080, 0x030b036d    ; 03dc0: v_dual_cndmask_b32 v109, 0, v49, s9 :: v_dual_cndmask_b32 v3, 0, v3, s11
    dd 0xbfc00000    ; 03dcc: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x0c070080, 0x6e0a3907    ; 03dd0: v_dual_cndmask_b32 v7, 0, v7, s12 :: v_dual_cndmask_b32 v110, 0, v57, s10
    dd 0xd501000b, 0x00361680    ; 03ddc: v_cndmask_b32_e64 v11, 0, v11, s13
    dd 0xcf249080, 0x0e130080, 0x290f2913    ; 03de4: v_dual_cndmask_b32 v19, 0, v19, s14 :: v_dual_cndmask_b32 v41, 0, v41, s15
    dd 0xd501002d, 0x00425a80    ; 03df0: v_cndmask_b32_e64 v45, 0, v45, s16
    dd 0xd5010031, 0x00466280    ; 03df8: v_cndmask_b32_e64 v49, 0, v49, s17
    dd 0xcf249080, 0x12390080, 0x6f1f4239    ; 03e00: v_dual_cndmask_b32 v57, 0, v57, s18 :: v_dual_cndmask_b32 v111, 0, v66, s31
    dd 0xd5010070, 0x00867c80    ; 03e0c: v_cndmask_b32_e64 v112, 0, v62, s33
    dd 0xd5010071, 0x008a7480    ; 03e14: v_cndmask_b32_e64 v113, 0, v58, s34
    dd 0xd5010072, 0x008e6c80    ; 03e1c: v_cndmask_b32_e64 v114, 0, v54, s35
    dd 0xd5010052, 0x0092a480    ; 03e24: v_cndmask_b32_e64 v82, 0, v82, s36
    dd 0xd501004e, 0x00969c80    ; 03e2c: v_cndmask_b32_e64 v78, 0, v78, s37
    dd 0xd501004a, 0x009a9480    ; 03e34: v_cndmask_b32_e64 v74, 0, v74, s38
    dd 0xd5010046, 0x009e8c80    ; 03e3c: v_cndmask_b32_e64 v70, 0, v70, s39
    dd 0xd5010042, 0x00a28480    ; 03e44: v_cndmask_b32_e64 v66, 0, v66, s40
    dd 0xd501003e, 0x00a67c80    ; 03e4c: v_cndmask_b32_e64 v62, 0, v62, s41
    dd 0xd501003a, 0x00aa7480    ; 03e54: v_cndmask_b32_e64 v58, 0, v58, s42
    dd 0xcf249080, 0x2b360080, 0x73133336    ; 03e5c: v_dual_cndmask_b32 v54, 0, v54, s43 :: v_dual_cndmask_b32 v115, 0, v51, s19
    dd 0xd5010074, 0x00525e80    ; 03e68: v_cndmask_b32_e64 v116, 0, v47, s20
    dd 0xd5010075, 0x00565680    ; 03e70: v_cndmask_b32_e64 v117, 0, v43, s21
    dd 0xd5010076, 0x005a4e80    ; 03e78: v_cndmask_b32_e64 v118, 0, v39, s22
    dd 0xd5010033, 0x005e6680    ; 03e80: v_cndmask_b32_e64 v51, 0, v51, s23
    dd 0xd501002f, 0x00625e80    ; 03e88: v_cndmask_b32_e64 v47, 0, v47, s24
    dd 0xd501002b, 0x00665680    ; 03e90: v_cndmask_b32_e64 v43, 0, v43, s25
    dd 0xd5010027, 0x006a4e80    ; 03e98: v_cndmask_b32_e64 v39, 0, v39, s26
    dd 0xd5010077, 0x006ea680    ; 03ea0: v_cndmask_b32_e64 v119, 0, v83, s27
    dd 0xd5010078, 0x00729e80    ; 03ea8: v_cndmask_b32_e64 v120, 0, v79, s28
    dd 0xd5010079, 0x00769680    ; 03eb0: v_cndmask_b32_e64 v121, 0, v75, s29
    dd 0xd501007a, 0x007a8e80    ; 03eb8: v_cndmask_b32_e64 v122, 0, v71, s30
    dd 0xd501007b, 0x007e8680    ; 03ec0: v_cndmask_b32_e64 v123, 0, v67, s31
    dd 0xd501007c, 0x00867e80    ; 03ec8: v_cndmask_b32_e64 v124, 0, v63, s33
    dd 0xd501007d, 0x008a7680    ; 03ed0: v_cndmask_b32_e64 v125, 0, v59, s34
    dd 0xd501007e, 0x008e6e80    ; 03ed8: v_cndmask_b32_e64 v126, 0, v55, s35
    dd 0xd5010053, 0x0092a680    ; 03ee0: v_cndmask_b32_e64 v83, 0, v83, s36
    dd 0xd501004f, 0x00969e80    ; 03ee8: v_cndmask_b32_e64 v79, 0, v79, s37
    dd 0xd501004b, 0x009a9680    ; 03ef0: v_cndmask_b32_e64 v75, 0, v75, s38
    dd 0xd5010047, 0x009e8e80    ; 03ef8: v_cndmask_b32_e64 v71, 0, v71, s39
    dd 0xd5010043, 0x00a28680    ; 03f00: v_cndmask_b32_e64 v67, 0, v67, s40
    dd 0xd501003f, 0x00a67e80    ; 03f08: v_cndmask_b32_e64 v63, 0, v63, s41
    dd 0xd501003b, 0x00aa7680    ; 03f10: v_cndmask_b32_e64 v59, 0, v59, s42
    dd 0xcf249080, 0x2b370080, 0x7f133437    ; 03f18: v_dual_cndmask_b32 v55, 0, v55, s43 :: v_dual_cndmask_b32 v127, 0, v52, s19
    dd 0xd5010080, 0x00526080    ; 03f24: v_cndmask_b32_e64 v128, 0, v48, s20
    dd 0xd5010081, 0x00565880    ; 03f2c: v_cndmask_b32_e64 v129, 0, v44, s21
    dd 0xd5010082, 0x005a5080    ; 03f34: v_cndmask_b32_e64 v130, 0, v40, s22
    dd 0xd5010034, 0x005e6880    ; 03f3c: v_cndmask_b32_e64 v52, 0, v52, s23
    dd 0xd5010030, 0x00626080    ; 03f44: v_cndmask_b32_e64 v48, 0, v48, s24
    dd 0xd501002c, 0x00665880    ; 03f4c: v_cndmask_b32_e64 v44, 0, v44, s25
    dd 0xd5010028, 0x006a5080    ; 03f54: v_cndmask_b32_e64 v40, 0, v40, s26
    dd 0xd5010083, 0x006ea880    ; 03f5c: v_cndmask_b32_e64 v131, 0, v84, s27
    dd 0xd5010084, 0x0072a080    ; 03f64: v_cndmask_b32_e64 v132, 0, v80, s28
    dd 0xd5010085, 0x00769880    ; 03f6c: v_cndmask_b32_e64 v133, 0, v76, s29
    dd 0xd5010086, 0x007a9080    ; 03f74: v_cndmask_b32_e64 v134, 0, v72, s30
    dd 0xd5010087, 0x007e8880    ; 03f7c: v_cndmask_b32_e64 v135, 0, v68, s31
    dd 0xd5010088, 0x00868080    ; 03f84: v_cndmask_b32_e64 v136, 0, v64, s33
    dd 0xd5010089, 0x008a7880    ; 03f8c: v_cndmask_b32_e64 v137, 0, v60, s34
    dd 0xd501008a, 0x008e7080    ; 03f94: v_cndmask_b32_e64 v138, 0, v56, s35
    dd 0xd5010054, 0x0092a880    ; 03f9c: v_cndmask_b32_e64 v84, 0, v84, s36
    dd 0xd5010050, 0x0096a080    ; 03fa4: v_cndmask_b32_e64 v80, 0, v80, s37
    dd 0xd501004c, 0x009a9880    ; 03fac: v_cndmask_b32_e64 v76, 0, v76, s38
    dd 0xd5010048, 0x009e9080    ; 03fb4: v_cndmask_b32_e64 v72, 0, v72, s39
    dd 0xd5010044, 0x00a28880    ; 03fbc: v_cndmask_b32_e64 v68, 0, v68, s40
    dd 0xd5010040, 0x00a68080    ; 03fc4: v_cndmask_b32_e64 v64, 0, v64, s41
    dd 0xd501003c, 0x00aa7880    ; 03fcc: v_cndmask_b32_e64 v60, 0, v60, s42
    dd 0xcf250080, 0x2b380168, 0x67006738    ; 03fd4: v_dual_cndmask_b32 v56, 0, v56, s43 :: v_dual_add_nc_u32 v103, v104, v103
    dd 0x4a060707    ; 03fe0: v_add_nc_u32_e32 v3, v7, v3
    dd 0xd6550007, 0x0582bf57    ; 03fe4: v_add3_u32 v7, v87, v95, v96
    dd 0xd6550026, 0x04aa4d5c    ; 03fec: v_add3_u32 v38, v92, v38, v42
    dd 0x4a54e571    ; 03ff4: v_add_nc_u32_e32 v42, v113, v114
    dd 0x4a6c6d3a    ; 03ff8: v_add_nc_u32_e32 v54, v58, v54
    dd 0xd655003a, 0x05d6ed58    ; 03ffc: v_add3_u32 v58, v88, v118, v117
    dd 0xd6550027, 0x04ae4f5d    ; 04004: v_add3_u32 v39, v93, v39, v43
    dd 0xcf41017d, 0x007e013b, 0x3700372b    ; 0400c: v_dual_add_nc_u32 v43, v125, v126 :: v_dual_add_nc_u32 v55, v59, v55
    dd 0xd655003b, 0x06070559    ; 04018: v_add3_u32 v59, v89, v130, v129
    dd 0xd6550028, 0x04b2515e    ; 04020: v_add3_u32 v40, v94, v40, v44
    dd 0xcf410189, 0x008a013c, 0x3800382c    ; 04028: v_dual_add_nc_u32 v44, v137, v138 :: v_dual_add_nc_u32 v56, v60, v56
    dd 0xd655003c, 0x05aad367    ; 04034: v_add3_u32 v60, v103, v105, v106
    dd 0xd6550003, 0x044e1703    ; 0403c: v_add3_u32 v3, v3, v11, v19
    dd 0xd6550007, 0x058ac307    ; 04044: v_add3_u32 v7, v7, v97, v98
    dd 0xd655000b, 0x04ca5d26    ; 0404c: v_add3_u32 v11, v38, v46, v50
    dd 0xd6550013, 0x05bee12a    ; 04054: v_add3_u32 v19, v42, v112, v111
    dd 0xd6550026, 0x050a7d36    ; 0405c: v_add3_u32 v38, v54, v62, v66
    dd 0xd655002a, 0x05cee93a    ; 04064: v_add3_u32 v42, v58, v116, v115
    dd 0xd6550027, 0x04ce5f27    ; 0406c: v_add3_u32 v39, v39, v47, v51
    dd 0xd655002b, 0x05eef92b    ; 04074: v_add3_u32 v43, v43, v124, v123
    dd 0xd655002e, 0x050e7f37    ; 0407c: v_add3_u32 v46, v55, v63, v67
    dd 0xd655002f, 0x05ff013b    ; 04084: v_add3_u32 v47, v59, v128, v127
    dd 0xd6550028, 0x04d26128    ; 0408c: v_add3_u32 v40, v40, v48, v52
    dd 0xd655002c, 0x061f112c    ; 04094: v_add3_u32 v44, v44, v136, v135
    dd 0xd6550030, 0x05128138    ; 0409c: v_add3_u32 v48, v56, v64, v68
    dd 0xd6550032, 0x05b2d73c    ; 040a4: v_add3_u32 v50, v60, v107, v108
    dd 0xd6550003, 0x04b65303    ; 040ac: v_add3_u32 v3, v3, v41, v45
    dd 0x365216ff, 0x00ff00ff    ; 040b4: v_and_b32_e32 v41, 0xff00ff, v11
    dd 0x32161688    ; 040bc: v_lshrrev_b32_e32 v11, 8, v11
    dd 0x365a0eff, 0x00ff00ff    ; 040c0: v_and_b32_e32 v45, 0xff00ff, v7
    dd 0x320e0e88    ; 040c8: v_lshrrev_b32_e32 v7, 8, v7
    dd 0xd6550013, 0x0592c713    ; 040cc: v_add3_u32 v19, v19, v99, v100
    dd 0xd6550026, 0x052a8d26    ; 040d4: v_add3_u32 v38, v38, v70, v74
    dd 0x36664eff, 0x00ff00ff    ; 040dc: v_and_b32_e32 v51, 0xff00ff, v39
    dd 0xbe8300ff, 0x00ff00ff    ; 040e4: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 040ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00270003, 0x34402a27    ; 040f0: v_dual_lshrrev_b32 v39, 8, v39 :: v_dual_bitop2_b32 v52, s3, v42 bitop3:0x40
    dd 0x32545488    ; 040fc: v_lshrrev_b32_e32 v42, 8, v42
    dd 0xd655002b, 0x05e6f52b    ; 04100: v_add3_u32 v43, v43, v122, v121
    dd 0xd655002e, 0x052e8f2e    ; 04108: v_add3_u32 v46, v46, v71, v75
    dd 0x366c50ff, 0x00ff00ff    ; 04110: v_and_b32_e32 v54, 0xff00ff, v40
    dd 0xbe8300ff, 0x00ff00ff    ; 04118: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 04120: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00280003, 0x37402f28    ; 04124: v_dual_lshrrev_b32 v40, 8, v40 :: v_dual_bitop2_b32 v55, s3, v47 bitop3:0x40
    dd 0x325e5e88    ; 04130: v_lshrrev_b32_e32 v47, 8, v47
    dd 0xd655002c, 0x06170d2c    ; 04134: v_add3_u32 v44, v44, v134, v133
    dd 0xd6550030, 0x05329130    ; 0413c: v_add3_u32 v48, v48, v72, v76
    dd 0xd6550032, 0x05badb32    ; 04144: v_add3_u32 v50, v50, v109, v110
    dd 0xd6550003, 0x04e66303    ; 0414c: v_add3_u32 v3, v3, v49, v57
    dd 0x361616ff, 0x00ff00ff    ; 04154: v_and_b32_e32 v11, 0xff00ff, v11
    dd 0x360e0eff, 0x00ff00ff    ; 0415c: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0xd6550013, 0x059acb13    ; 04164: v_add3_u32 v19, v19, v101, v102
    dd 0xd6550026, 0x054a9d26    ; 0416c: v_add3_u32 v38, v38, v78, v82
    dd 0x364e4eff, 0x00ff00ff    ; 04174: v_and_b32_e32 v39, 0xff00ff, v39
    dd 0x365454ff, 0x00ff00ff    ; 0417c: v_and_b32_e32 v42, 0xff00ff, v42
    dd 0xd655002b, 0x05def12b    ; 04184: v_add3_u32 v43, v43, v120, v119
    dd 0xd655002e, 0x054e9f2e    ; 0418c: v_add3_u32 v46, v46, v79, v83
    dd 0x365050ff, 0x00ff00ff    ; 04194: v_and_b32_e32 v40, 0xff00ff, v40
    dd 0x365e5eff, 0x00ff00ff    ; 0419c: v_and_b32_e32 v47, 0xff00ff, v47
    dd 0xd655002c, 0x060f092c    ; 041a4: v_add3_u32 v44, v44, v132, v131
    dd 0xd6550030, 0x0552a130    ; 041ac: v_add3_u32 v48, v48, v80, v84
    dd 0x366206ff, 0x00ff00ff    ; 041b4: v_and_b32_e32 v49, 0xff00ff, v3
    dd 0xbe8300ff, 0x00ff00ff    ; 041bc: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 041c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030003, 0x38403203    ; 041c8: v_dual_lshrrev_b32 v3, 8, v3 :: v_dual_bitop2_b32 v56, s3, v50 bitop3:0x40
    dd 0x32646488    ; 041d4: v_lshrrev_b32_e32 v50, 8, v50
    dd 0x36724cff, 0x00ff00ff    ; 041d8: v_and_b32_e32 v57, 0xff00ff, v38
    dd 0xbe8300ff, 0x00ff00ff    ; 041e0: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00260003, 0x3a401326    ; 041e8: v_dual_lshrrev_b32 v38, 8, v38 :: v_dual_bitop2_b32 v58, s3, v19 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 041f4: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 041fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00130003, 0x3b402e13    ; 04200: v_dual_lshrrev_b32 v19, 8, v19 :: v_dual_bitop2_b32 v59, s3, v46 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 0420c: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x002e0003, 0x3c402b2e    ; 04214: v_dual_lshrrev_b32 v46, 8, v46 :: v_dual_bitop2_b32 v60, s3, v43 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 04220: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 04228: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x002b0003, 0x3e40302b    ; 0422c: v_dual_lshrrev_b32 v43, 8, v43 :: v_dual_bitop2_b32 v62, s3, v48 bitop3:0x40
    dd 0x32606088    ; 04238: v_lshrrev_b32_e32 v48, 8, v48
    dd 0x367e58ff, 0x00ff00ff    ; 0423c: v_and_b32_e32 v63, 0xff00ff, v44
    dd 0xbe8300ff, 0x00ff00ff    ; 04244: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x002c0003, 0x0340032c    ; 0424c: v_dual_lshrrev_b32 v44, 8, v44 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0x366464ff, 0x00ff00ff    ; 04258: v_and_b32_e32 v50, 0xff00ff, v50
    dd 0xd6550029, 0x04c65339    ; 04260: v_add3_u32 v41, v57, v41, v49
    dd 0x364c4cff, 0x00ff00ff    ; 04268: v_and_b32_e32 v38, 0xff00ff, v38
    dd 0xd655002d, 0x04e25b3a    ; 04270: v_add3_u32 v45, v58, v45, v56
    dd 0x362626ff, 0x00ff00ff    ; 04278: v_and_b32_e32 v19, 0xff00ff, v19
    dd 0xd6550031, 0x04eeb533    ; 04280: v_add3_u32 v49, v51, v90, v59
    dd 0x365c5cff, 0x00ff00ff    ; 04288: v_and_b32_e32 v46, 0xff00ff, v46
    dd 0xd6550033, 0x04f2ab34    ; 04290: v_add3_u32 v51, v52, v85, v60
    dd 0x365656ff, 0x00ff00ff    ; 04298: v_and_b32_e32 v43, 0xff00ff, v43
    dd 0xd6550034, 0x04fab736    ; 042a0: v_add3_u32 v52, v54, v91, v62
    dd 0x366060ff, 0x00ff00ff    ; 042a8: v_and_b32_e32 v48, 0xff00ff, v48
    dd 0xd6550036, 0x04fead37    ; 042b0: v_add3_u32 v54, v55, v86, v63
    dd 0x365858ff, 0x00ff00ff    ; 042b8: v_and_b32_e32 v44, 0xff00ff, v44
    dd 0xd6550003, 0x040e1726    ; 042c0: v_add3_u32 v3, v38, v11, v3
    dd 0xd6550007, 0x04ca0f13    ; 042c8: v_add3_u32 v7, v19, v7, v50
    dd 0xd655000b, 0x04ba9b27    ; 042d0: v_add3_u32 v11, v39, v77, v46
    dd 0xd6550013, 0x04ae6b2a    ; 042d8: v_add3_u32 v19, v42, v53, v43
    dd 0xd6550027, 0x04c2a328    ; 042e0: v_add3_u32 v39, v40, v81, v48
    dd 0xd655002b, 0x04b2932f    ; 042e8: v_add3_u32 v43, v47, v73, v44
    dd 0xbe8300ff, 0x000003ff    ; 042f0: s_mov_b32 s3, 0x3ff
    dd 0xbf8704a9    ; 042f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00290003, 0x26402928    ; 042fc: v_dual_lshrrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v38, s3, v41 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 04308: s_mov_b32 s3, 0x3ff
    dd 0xcf552090, 0x00310003, 0x2a40312c    ; 04310: v_dual_lshrrev_b32 v44, 16, v49 :: v_dual_bitop2_b32 v42, s3, v49 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 0431c: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 04324: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00340003, 0x2e40342f    ; 04328: v_dual_lshrrev_b32 v47, 16, v52 :: v_dual_bitop2_b32 v46, s3, v52 bitop3:0x40
    dd 0x36605aff, 0x000003ff    ; 04334: v_and_b32_e32 v48, 0x3ff, v45
    dd 0xbe8300ff, 0x000003ff    ; 0433c: s_mov_b32 s3, 0x3ff
    dd 0xcf552090, 0x002d0003, 0x3240332d    ; 04344: v_dual_lshrrev_b32 v45, 16, v45 :: v_dual_bitop2_b32 v50, s3, v51 bitop3:0x40
    dd 0xbe8300ff, 0x000003ff    ; 04350: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 04358: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00330003, 0x35403633    ; 0435c: v_dual_lshrrev_b32 v51, 16, v51 :: v_dual_bitop2_b32 v53, s3, v54 bitop3:0x40
    dd 0x326c6c90    ; 04368: v_lshrrev_b32_e32 v54, 16, v54
    dd 0xbe8300ff, 0x000003ff    ; 0436c: s_mov_b32 s3, 0x3ff
    dd 0xcf41208f, 0x00260003, 0x38400337    ; 04374: v_dual_add_nc_u32 v55, 15, v38 :: v_dual_bitop2_b32 v56, s3, v3 bitop3:0x40
    dd 0xcf41508f, 0x00280090, 0x3a000339    ; 04380: v_dual_add_nc_u32 v57, 15, v40 :: v_dual_lshrrev_b32 v58, 16, v3
    dd 0xbe8300ff, 0x000003ff    ; 0438c: s_mov_b32 s3, 0x3ff
    dd 0xbf8704b9    ; 04394: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x002a0003, 0x3c400b3b    ; 04398: v_dual_add_nc_u32 v59, 15, v42 :: v_dual_bitop2_b32 v60, s3, v11 bitop3:0x40
    dd 0xcf41508f, 0x002c0090, 0x3f000b3e    ; 043a4: v_dual_add_nc_u32 v62, 15, v44 :: v_dual_lshrrev_b32 v63, 16, v11
    dd 0xbe8300ff, 0x000003ff    ; 043b0: s_mov_b32 s3, 0x3ff
    dd 0xcf41208f, 0x002e0003, 0x42402740    ; 043b8: v_dual_add_nc_u32 v64, 15, v46 :: v_dual_bitop2_b32 v66, s3, v39 bitop3:0x40
    dd 0x4a5e5e8f    ; 043c4: v_add_nc_u32_e32 v47, 15, v47
    dd 0x32864e90    ; 043c8: v_lshrrev_b32_e32 v67, 16, v39
    dd 0xd6560026, 0x04c12129    ; 043cc: v_lshl_or_b32 v38, v41, 16, v48
    dd 0x36880eff, 0x000003ff    ; 043d4: v_and_b32_e32 v68, 0x3ff, v7
    dd 0xd6570028, 0x04b5ff29, 0x03ff0000    ; 043dc: v_and_or_b32 v40, v41, 0x3ff0000, v45
    dd 0x320e0e90    ; 043e8: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd656002a, 0x04c92131    ; 043ec: v_lshl_or_b32 v42, v49, 16, v50
    dd 0x365226ff, 0x000003ff    ; 043f4: v_and_b32_e32 v41, 0x3ff, v19
    dd 0xd657002c, 0x04cdff31, 0x03ff0000    ; 043fc: v_and_or_b32 v44, v49, 0x3ff0000, v51
    dd 0x32262690    ; 04408: v_lshrrev_b32_e32 v19, 16, v19
    dd 0xd656002e, 0x04d52134    ; 0440c: v_lshl_or_b32 v46, v52, 16, v53
    dd 0x365a56ff, 0x000003ff    ; 04414: v_and_b32_e32 v45, 0x3ff, v43
    dd 0xd6570030, 0x04d9ff34, 0x03ff0000    ; 0441c: v_and_or_b32 v48, v52, 0x3ff0000, v54
    dd 0x32565690    ; 04428: v_lshrrev_b32_e32 v43, 16, v43
    dd 0xcf550084, 0x0037008f, 0x33003831    ; 0442c: v_dual_lshrrev_b32 v49, 4, v55 :: v_dual_add_nc_u32 v51, 15, v56
    dd 0xcf550084, 0x0039008f, 0x37003a35    ; 04438: v_dual_lshrrev_b32 v53, 4, v57 :: v_dual_add_nc_u32 v55, 15, v58
    dd 0xcf550084, 0x003b008f, 0x3b003c39    ; 04444: v_dual_lshrrev_b32 v57, 4, v59 :: v_dual_add_nc_u32 v59, 15, v60
    dd 0xcf550084, 0x003e008f, 0x3f003f3e    ; 04450: v_dual_lshrrev_b32 v62, 4, v62 :: v_dual_add_nc_u32 v63, 15, v63
    dd 0xcf550084, 0x0040008f, 0x42004240    ; 0445c: v_dual_lshrrev_b32 v64, 4, v64 :: v_dual_add_nc_u32 v66, 15, v66
    dd 0x328c5e84    ; 04468: v_lshrrev_b32_e32 v70, 4, v47
    dd 0x4a5e868f    ; 0446c: v_add_nc_u32_e32 v47, 15, v67
    dd 0xd6560032, 0x05112103    ; 04470: v_lshl_or_b32 v50, v3, 16, v68
    dd 0xd6570034, 0x041dff03, 0x03ff0000    ; 04478: v_and_or_b32 v52, v3, 0x3ff0000, v7
    dd 0xd6560036, 0x04a5210b    ; 04484: v_lshl_or_b32 v54, v11, 16, v41
    dd 0xd6570038, 0x044dff0b, 0x03ff0000    ; 0448c: v_and_or_b32 v56, v11, 0x3ff0000, v19
    dd 0xd656003a, 0x04b52127    ; 04498: v_lshl_or_b32 v58, v39, 16, v45
    dd 0xd657003c, 0x04adff27, 0x03ff0000    ; 044a0: v_and_or_b32 v60, v39, 0x3ff0000, v43
    dd 0x32066684    ; 044ac: v_lshrrev_b32_e32 v3, 4, v51
    dd 0x320e6e84    ; 044b0: v_lshrrev_b32_e32 v7, 4, v55
    dd 0x32167684    ; 044b4: v_lshrrev_b32_e32 v11, 4, v59
    dd 0xcf555084, 0x003f0084, 0x27004213    ; 044b8: v_dual_lshrrev_b32 v19, 4, v63 :: v_dual_lshrrev_b32 v39, 4, v66
    dd 0xbf870094    ; 044c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550084, 0x002f0103, 0x03003129    ; 044c8: v_dual_lshrrev_b32 v41, 4, v47 :: v_dual_add_nc_u32 v3, v3, v49
    dd 0x4a566b03    ; 044d4: v_add_nc_u32_e32 v43, v3, v53
    dd 0xbf870091    ; 044d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f2b    ; 044dc: v_add_nc_u32_e32 v7, v43, v7
    dd 0x4a5a7307    ; 044e0: v_add_nc_u32_e32 v45, v7, v57
    dd 0xbf870091    ; 044e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a16172d    ; 044e8: v_add_nc_u32_e32 v11, v45, v11
    dd 0x4a5e7d0b    ; 044ec: v_add_nc_u32_e32 v47, v11, v62
    dd 0xbf870091    ; 044f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a26272f    ; 044f4: v_add_nc_u32_e32 v19, v47, v19
    dd 0x4a768113    ; 044f8: v_add_nc_u32_e32 v59, v19, v64
    dd 0xbf870091    ; 044fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a7c4f3b    ; 04500: v_add_nc_u32_e32 v62, v59, v39
    dd 0xd6550027, 0x04a68d3e    ; 04504: v_add3_u32 v39, v62, v70, v41
    dd 0xbf870091    ; 0450c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a524efa, 0xff091127    ; 04510: v_add_nc_u32_dpp v41, v39, v39 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5252fa, 0xff091229    ; 04518: v_add_nc_u32_dpp v41, v41, v41 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04520: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a5252fa, 0xff091429    ; 04524: v_add_nc_u32_dpp v41, v41, v41 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a5252fa, 0xff091829    ; 0452c: v_add_nc_u32_dpp v41, v41, v41 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04534: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f29    ; 04538: v_readlane_b32 s3, v41, 15
    dd 0xd5010033, 0x01a80680    ; 04540: v_cndmask_b32_e64 v51, 0, s3, vcc_lo
    dd 0xbf870091    ; 04548: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a526729    ; 0454c: v_add_nc_u32_e32 v41, v41, v51
    dd 0x4c4e4f29    ; 04550: v_sub_nc_u32_e32 v39, v41, v39
    dd 0xd7600003, 0x02013f29    ; 04554: v_readlane_b32 s3, v41, 31
    dd 0xbf870002    ; 0455c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf410127, 0x00310127, 0x29000333    ; 04560: v_dual_add_nc_u32 v51, v39, v49 :: v_dual_add_nc_u32 v41, v39, v3
    dd 0x4a6a5727    ; 0456c: v_add_nc_u32_e32 v53, v39, v43
    dd 0xcf410127, 0x00070127, 0x37002d2b    ; 04570: v_dual_add_nc_u32 v43, v39, v7 :: v_dual_add_nc_u32 v55, v39, v45
    dd 0xbf882f9f    ; 0457c: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x0032263d    ; 04580: ds_store_2addr_b64 v61, v[38:39], v[50:51] offset0:192 offset1:224
    dd 0x4a5a1727    ; 04588: v_add_nc_u32_e32 v45, v39, v11
    dd 0xbf882f9f    ; 0458c: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x00342841    ; 04590: ds_store_2addr_b64 v65, v[40:41], v[52:53] offset1:32
    dd 0x4a725f27    ; 04598: v_add_nc_u32_e32 v57, v39, v47
    dd 0xbf882f9f    ; 0459c: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x00362a41    ; 045a0: ds_store_2addr_b64 v65, v[42:43], v[54:55] offset0:64 offset1:96
    dd 0x4a5e2727    ; 045a8: v_add_nc_u32_e32 v47, v39, v19
    dd 0xcf410127, 0x003b0127, 0x31003e3b    ; 045ac: v_dual_add_nc_u32 v59, v39, v59 :: v_dual_add_nc_u32 v49, v39, v62
    dd 0xbf882f9f    ; 045b8: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x00382c41    ; 045bc: ds_store_2addr_b64 v65, v[44:45], v[56:57] offset0:128 offset1:160
    dd 0xbf880f9f    ; 045c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd938e0c0, 0x003a2e41    ; 045c8: ds_store_2addr_b64 v65, v[46:47], v[58:59] offset0:192 offset1:224
    dd 0xbf88ff83    ; 045d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a7a8d31    ; 045d4: v_add_nc_u32_e32 v61, v49, v70
    dd 0xbf880f9f    ; 045d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382000, 0x003c3045    ; 045dc: ds_store_2addr_b64 v69, v[48:49], v[60:61] offset1:32
    dd 0xbfc50000    ; 045e4: s_wait_xcnt 0x0
    dd 0xbe842000    ; 045e8: s_and_saveexec_b32 s4, s0
    dd 0xbf870009    ; 045ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d04047e    ; 045f0: s_xor_b32 s4, exec_lo, s4
    dd 0xbfa50008    ; 045f4: s_cbranch_execz 8
    dd 0xbf068036    ; 045f8: s_cmp_eq_u32 s54, 0
    dd 0x7e060280    ; 045fc: v_mov_b32_e32 v3, 0
    dd 0x980580c1    ; 04600: s_cselect_b32 s5, -1, 0
    dd 0x7e0e0203    ; 04604: v_mov_b32_e32 v7, s3
    dd 0x8b2c7e05    ; 04608: s_and_b32 s44, s5, exec_lo
    dd 0xbf880f9f    ; 0460c: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ba00, 0x00000703    ; 04610: ds_store_b32 v3, v7 offset:47616
    dd 0x8c7e047e    ; 04618: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfa00002    ; 0461c: s_branch 2
    dd 0xbeae00c1    ; 04620: s_mov_b32 s46, -1
    dd 0xbeac0080    ; 04624: s_mov_b32 s44, 0
    dd 0x8b6a2e7e    ; 04628: s_and_b32 vcc_lo, exec_lo, s46
    dd 0xbfa30261    ; 0462c: s_cbranch_vccz 609
    dd 0xbf88ff83    ; 04630: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850007    ; 04634: s_clause 0x7
    dd 0xee05007c, 0x00000003, 0x000a8024    ; 04638: global_load_b32 v3, v[36:37], off offset:2688
    dd 0xee05007c, 0x00000007, 0x00090024    ; 04644: global_load_b32 v7, v[36:37], off offset:2304
    dd 0xee05007c, 0x0000000b, 0x00078024    ; 04650: global_load_b32 v11, v[36:37], off offset:1920
    dd 0xee05007c, 0x00000013, 0x00060024    ; 0465c: global_load_b32 v19, v[36:37], off offset:1536
    dd 0xee05007c, 0x00000026, 0x00048024    ; 04668: global_load_b32 v38, v[36:37], off offset:1152
    dd 0xee05007c, 0x00000027, 0x00030024    ; 04674: global_load_b32 v39, v[36:37], off offset:768
    dd 0xee05007c, 0x00000028, 0x00018024    ; 04680: global_load_b32 v40, v[36:37], off offset:384
    dd 0xee05007c, 0x00000029, 0x00000024    ; 0468c: global_load_b32 v41, v[36:37], off
    dd 0x7c92008f    ; 04698: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0xbfc50000    ; 0469c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 046a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30480083    ; 046a4: v_lshlrev_b32_e32 v36, 3, v0
    dd 0x84142dc1    ; 046a8: s_lshl_b32 s20, -1, s45
    dd 0x841536c1    ; 046ac: s_lshl_b32 s21, -1, s54
    dd 0xbf870099    ; 046b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf0c8715    ; 046b4: s_bitcmp0_b32 s21, 7
    dd 0x4a4a48ff, 0x0000a800    ; 046b8: v_add_nc_u32_e32 v37, 0xa800, v36
    dd 0x4a5448ff, 0x0000b000    ; 046c0: v_add_nc_u32_e32 v42, 0xb000, v36
    dd 0x4a4848ff, 0x0000b800    ; 046c8: v_add_nc_u32_e32 v36, 0xb800, v36
    dd 0x980380c1    ; 046d0: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8615    ; 046d4: s_bitcmp0_b32 s21, 6
    dd 0xbfc0000c    ; 046d8: s_wait_loadcnt 0xc
    dd 0xcf249080, 0x03220080, 0x2c03232b    ; 046dc: v_dual_cndmask_b32 v43, 0, v34, s3 :: v_dual_cndmask_b32 v44, 0, v35, s3
    dd 0x980480c1    ; 046e8: s_cselect_b32 s4, -1, 0
    dd 0xbf0c8515    ; 046ec: s_bitcmp0_b32 s21, 5
    dd 0xcf249080, 0x04200080, 0x2e04212d    ; 046f0: v_dual_cndmask_b32 v45, 0, v32, s4 :: v_dual_cndmask_b32 v46, 0, v33, s4
    dd 0x980580c1    ; 046fc: s_cselect_b32 s5, -1, 0
    dd 0xbf0c8415    ; 04700: s_bitcmp0_b32 s21, 4
    dd 0xcf249080, 0x051e0080, 0x30051f2f    ; 04704: v_dual_cndmask_b32 v47, 0, v30, s5 :: v_dual_cndmask_b32 v48, 0, v31, s5
    dd 0x980680c1    ; 04710: s_cselect_b32 s6, -1, 0
    dd 0xbf0c8315    ; 04714: s_bitcmp0_b32 s21, 3
    dd 0xcf249080, 0x061c0080, 0x32061d31    ; 04718: v_dual_cndmask_b32 v49, 0, v28, s6 :: v_dual_cndmask_b32 v50, 0, v29, s6
    dd 0x980780c1    ; 04724: s_cselect_b32 s7, -1, 0
    dd 0xbf0c8215    ; 04728: s_bitcmp0_b32 s21, 2
    dd 0xcf249080, 0x071a0080, 0x34071b33    ; 0472c: v_dual_cndmask_b32 v51, 0, v26, s7 :: v_dual_cndmask_b32 v52, 0, v27, s7
    dd 0x980880c1    ; 04738: s_cselect_b32 s8, -1, 0
    dd 0xbf0c8115    ; 0473c: s_bitcmp0_b32 s21, 1
    dd 0xcf249080, 0x08180080, 0x36081935    ; 04740: v_dual_cndmask_b32 v53, 0, v24, s8 :: v_dual_cndmask_b32 v54, 0, v25, s8
    dd 0x980980c1    ; 0474c: s_cselect_b32 s9, -1, 0
    dd 0xbf0c8015    ; 04750: s_bitcmp0_b32 s21, 0
    dd 0xcf249080, 0x09160080, 0x38091737    ; 04754: v_dual_cndmask_b32 v55, 0, v22, s9 :: v_dual_cndmask_b32 v56, 0, v23, s9
    dd 0x980a80c1    ; 04760: s_cselect_b32 s10, -1, 0
    dd 0xbf0c8714    ; 04764: s_bitcmp0_b32 s20, 7
    dd 0xcf249080, 0x0a140080, 0x3a0a1539    ; 04768: v_dual_cndmask_b32 v57, 0, v20, s10 :: v_dual_cndmask_b32 v58, 0, v21, s10
    dd 0x980b80c1    ; 04774: s_cselect_b32 s11, -1, 0
    dd 0xbf0c8614    ; 04778: s_bitcmp0_b32 s20, 6
    dd 0xcf249080, 0x0b220080, 0x230b2322    ; 0477c: v_dual_cndmask_b32 v34, 0, v34, s11 :: v_dual_cndmask_b32 v35, 0, v35, s11
    dd 0xbf870142    ; 04788: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf410137, 0x00390138, 0x38003a37    ; 0478c: v_dual_add_nc_u32 v55, v55, v57 :: v_dual_add_nc_u32 v56, v56, v58
    dd 0x980c80c1    ; 04798: s_cselect_b32 s12, -1, 0
    dd 0xbf0c8514    ; 0479c: s_bitcmp0_b32 s20, 5
    dd 0xcf249080, 0x0c200080, 0x210c2120    ; 047a0: v_dual_cndmask_b32 v32, 0, v32, s12 :: v_dual_cndmask_b32 v33, 0, v33, s12
    dd 0xd6550033, 0x04ce6b37    ; 047ac: v_add3_u32 v51, v55, v53, v51
    dd 0xd6550034, 0x04d26d38    ; 047b4: v_add3_u32 v52, v56, v54, v52
    dd 0x980d80c1    ; 047bc: s_cselect_b32 s13, -1, 0
    dd 0xbf0c8414    ; 047c0: s_bitcmp0_b32 s20, 4
    dd 0xcf249080, 0x0d1e0080, 0x1f0d1f1e    ; 047c4: v_dual_cndmask_b32 v30, 0, v30, s13 :: v_dual_cndmask_b32 v31, 0, v31, s13
    dd 0xd655002f, 0x04be6333    ; 047d0: v_add3_u32 v47, v51, v49, v47
    dd 0xd6550030, 0x04c26534    ; 047d8: v_add3_u32 v48, v52, v50, v48
    dd 0x980e80c1    ; 047e0: s_cselect_b32 s14, -1, 0
    dd 0xbf0c8314    ; 047e4: s_bitcmp0_b32 s20, 3
    dd 0xcf249080, 0x0e1c0080, 0x1d0e1d1c    ; 047e8: v_dual_cndmask_b32 v28, 0, v28, s14 :: v_dual_cndmask_b32 v29, 0, v29, s14
    dd 0xd655002b, 0x04ae5b2f    ; 047f4: v_add3_u32 v43, v47, v45, v43
    dd 0xd655002c, 0x04b25d30    ; 047fc: v_add3_u32 v44, v48, v46, v44
    dd 0x980f80c1    ; 04804: s_cselect_b32 s15, -1, 0
    dd 0xbf0c8214    ; 04808: s_bitcmp0_b32 s20, 2
    dd 0xcf249080, 0x0f1a0080, 0x1b0f1b1a    ; 0480c: v_dual_cndmask_b32 v26, 0, v26, s15 :: v_dual_cndmask_b32 v27, 0, v27, s15
    dd 0x365a56ff, 0x00ff00ff    ; 04818: v_and_b32_e32 v45, 0xff00ff, v43
    dd 0xbe9000ff, 0x00ff00ff    ; 04820: s_mov_b32 s16, 0xff00ff
    dd 0xbf870009    ; 04828: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x002b0010, 0x2e402c2b    ; 0482c: v_dual_lshrrev_b32 v43, 8, v43 :: v_dual_bitop2_b32 v46, s16, v44 bitop3:0x40
    dd 0x32585888    ; 04838: v_lshrrev_b32_e32 v44, 8, v44
    dd 0x981080c1    ; 0483c: s_cselect_b32 s16, -1, 0
    dd 0xbf0c8114    ; 04840: s_bitcmp0_b32 s20, 1
    dd 0xcf249080, 0x10180080, 0x19101918    ; 04844: v_dual_cndmask_b32 v24, 0, v24, s16 :: v_dual_cndmask_b32 v25, 0, v25, s16
    dd 0x365656ff, 0x00ff00ff    ; 04850: v_and_b32_e32 v43, 0xff00ff, v43
    dd 0x365858ff, 0x00ff00ff    ; 04858: v_and_b32_e32 v44, 0xff00ff, v44
    dd 0x981180c1    ; 04860: s_cselect_b32 s17, -1, 0
    dd 0xbf0c8014    ; 04864: s_bitcmp0_b32 s20, 0
    dd 0xcf249080, 0x11160080, 0x17111716    ; 04868: v_dual_cndmask_b32 v22, 0, v22, s17 :: v_dual_cndmask_b32 v23, 0, v23, s17
    dd 0x981280c1    ; 04874: s_cselect_b32 s18, -1, 0
    dd 0xbf0c8b15    ; 04878: s_bitcmp0_b32 s21, 11
    dd 0xcf249080, 0x12140080, 0x15121514    ; 0487c: v_dual_cndmask_b32 v20, 0, v20, s18 :: v_dual_cndmask_b32 v21, 0, v21, s18
    dd 0x981380c1    ; 04888: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8a15    ; 0488c: s_bitcmp0_b32 s21, 10
    dd 0xbfc00008    ; 04890: s_wait_loadcnt 0x8
    dd 0xcf249080, 0x13100080, 0x3013112f    ; 04894: v_dual_cndmask_b32 v47, 0, v16, s19 :: v_dual_cndmask_b32 v48, 0, v17, s19
    dd 0xcf250080, 0x13120116, 0x14001431    ; 048a0: v_dual_cndmask_b32 v49, 0, v18, s19 :: v_dual_add_nc_u32 v20, v22, v20
    dd 0x4a2a2b17    ; 048ac: v_add_nc_u32_e32 v21, v23, v21
    dd 0x981380c1    ; 048b0: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8915    ; 048b4: s_bitcmp0_b32 s21, 9
    dd 0xcf249080, 0x130c0080, 0x17130d16    ; 048b8: v_dual_cndmask_b32 v22, 0, v12, s19 :: v_dual_cndmask_b32 v23, 0, v13, s19
    dd 0xd5010032, 0x004e1c80    ; 048c4: v_cndmask_b32_e64 v50, 0, v14, s19
    dd 0xd6550014, 0x046a3114    ; 048cc: v_add3_u32 v20, v20, v24, v26
    dd 0xd6550015, 0x046e3315    ; 048d4: v_add3_u32 v21, v21, v25, v27
    dd 0x981380c1    ; 048dc: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8815    ; 048e0: s_bitcmp0_b32 s21, 8
    dd 0xcf249080, 0x13080080, 0x19130918    ; 048e4: v_dual_cndmask_b32 v24, 0, v8, s19 :: v_dual_cndmask_b32 v25, 0, v9, s19
    dd 0xd501001a, 0x004e1480    ; 048f0: v_cndmask_b32_e64 v26, 0, v10, s19
    dd 0xd6550014, 0x047a3914    ; 048f8: v_add3_u32 v20, v20, v28, v30
    dd 0xd6550015, 0x047e3b15    ; 04900: v_add3_u32 v21, v21, v29, v31
    dd 0x981380c1    ; 04908: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8b14    ; 0490c: s_bitcmp0_b32 s20, 11
    dd 0xcf249080, 0x13040080, 0x1c13051b    ; 04910: v_dual_cndmask_b32 v27, 0, v4, s19 :: v_dual_cndmask_b32 v28, 0, v5, s19
    dd 0xd501001d, 0x004e0c80    ; 0491c: v_cndmask_b32_e64 v29, 0, v6, s19
    dd 0xd6550014, 0x048a4114    ; 04924: v_add3_u32 v20, v20, v32, v34
    dd 0xd6550015, 0x048e4315    ; 0492c: v_add3_u32 v21, v21, v33, v35
    dd 0xbf870004    ; 04934: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf410118, 0x001b0119, 0x19001c18    ; 04938: v_dual_add_nc_u32 v24, v24, v27 :: v_dual_add_nc_u32 v25, v25, v28
    dd 0xbe9300ff, 0x00ff00ff    ; 04944: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 0494c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41211a, 0x001d0013, 0x1b40141a    ; 04950: v_dual_add_nc_u32 v26, v26, v29 :: v_dual_bitop2_b32 v27, s19, v20 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 0495c: s_mov_b32 s19, 0xff00ff
    dd 0xbf870249    ; 04964: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552088, 0x00140013, 0x1c401514    ; 04968: v_dual_lshrrev_b32 v20, 8, v20 :: v_dual_bitop2_b32 v28, s19, v21 bitop3:0x40
    dd 0x322a2a88    ; 04974: v_lshrrev_b32_e32 v21, 8, v21
    dd 0xd6550016, 0x04be2d18    ; 04978: v_add3_u32 v22, v24, v22, v47
    dd 0xd6550017, 0x04c22f19    ; 04980: v_add3_u32 v23, v25, v23, v48
    dd 0x362828ff, 0x00ff00ff    ; 04988: v_and_b32_e32 v20, 0xff00ff, v20
    dd 0xd6550018, 0x04c6651a    ; 04990: v_add3_u32 v24, v26, v50, v49
    dd 0xbe9300ff, 0x00ff00ff    ; 04998: s_mov_b32 s19, 0xff00ff
    dd 0xbf8704c9    ; 049a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00160013, 0x15401519    ; 049a4: v_dual_lshrrev_b32 v25, 8, v22 :: v_dual_bitop2_b32 v21, s19, v21 bitop3:0x40
    dd 0x362c2cff, 0x00ff00ff    ; 049b0: v_and_b32_e32 v22, 0xff00ff, v22
    dd 0x36342eff, 0x00ff00ff    ; 049b8: v_and_b32_e32 v26, 0xff00ff, v23
    dd 0xbe9300ff, 0x00ff00ff    ; 049c0: s_mov_b32 s19, 0xff00ff
    dd 0xcf552088, 0x00170013, 0x1d401817    ; 049c8: v_dual_lshrrev_b32 v23, 8, v23 :: v_dual_bitop2_b32 v29, s19, v24 bitop3:0x40
    dd 0x363232ff, 0x00ff00ff    ; 049d4: v_and_b32_e32 v25, 0xff00ff, v25
    dd 0xbf870003    ; 049dc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf550088, 0x0018011a, 0x1a002d18    ; 049e0: v_dual_lshrrev_b32 v24, 8, v24 :: v_dual_add_nc_u32 v26, v26, v45
    dd 0xbe9300ff, 0x00ff00ff    ; 049ec: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 049f4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41211d, 0x002e0013, 0x1740171d    ; 049f8: v_dual_add_nc_u32 v29, v29, v46 :: v_dual_bitop2_b32 v23, s19, v23 bitop3:0x40
    dd 0x981380c1    ; 04a04: s_cselect_b32 s19, -1, 0
    dd 0xbf8701a2    ; 04a08: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x363030ff, 0x00ff00ff    ; 04a0c: v_and_b32_e32 v24, 0xff00ff, v24
    dd 0xcf249080, 0x13100080, 0x11131110    ; 04a14: v_dual_cndmask_b32 v16, 0, v16, s19 :: v_dual_cndmask_b32 v17, 0, v17, s19
    dd 0xcf250080, 0x13120117, 0x17002b12    ; 04a20: v_dual_cndmask_b32 v18, 0, v18, s19 :: v_dual_add_nc_u32 v23, v23, v43
    dd 0xbe9300ff, 0x000001ff    ; 04a2c: s_mov_b32 s19, 0x1ff
    dd 0xbf870483    ; 04a34: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf412118, 0x002c0013, 0x1e401a18    ; 04a38: v_dual_add_nc_u32 v24, v24, v44 :: v_dual_bitop2_b32 v30, s19, v26 bitop3:0x40
    dd 0xbe9300ff, 0x000001ff    ; 04a44: s_mov_b32 s19, 0x1ff
    dd 0xbf8704b9    ; 04a4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x001a0013, 0x1f401d1a    ; 04a50: v_dual_lshrrev_b32 v26, 16, v26 :: v_dual_bitop2_b32 v31, s19, v29 bitop3:0x40
    dd 0x36402eff, 0x000001ff    ; 04a5c: v_and_b32_e32 v32, 0x1ff, v23
    dd 0xbe9300ff, 0x000001ff    ; 04a64: s_mov_b32 s19, 0x1ff
    dd 0xcf552090, 0x00170013, 0x21401817    ; 04a6c: v_dual_lshrrev_b32 v23, 16, v23 :: v_dual_bitop2_b32 v33, s19, v24 bitop3:0x40
    dd 0xcf555090, 0x001d0090, 0x1800181d    ; 04a78: v_dual_lshrrev_b32 v29, 16, v29 :: v_dual_lshrrev_b32 v24, 16, v24
    dd 0xbf0c8a14    ; 04a84: s_bitcmp0_b32 s20, 10
    dd 0x981380c1    ; 04a88: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8914    ; 04a8c: s_bitcmp0_b32 s20, 9
    dd 0xcf249080, 0x130c0080, 0x0d130d0c    ; 04a90: v_dual_cndmask_b32 v12, 0, v12, s19 :: v_dual_cndmask_b32 v13, 0, v13, s19
    dd 0xd501000e, 0x004e1c80    ; 04a9c: v_cndmask_b32_e64 v14, 0, v14, s19
    dd 0x981380c1    ; 04aa4: s_cselect_b32 s19, -1, 0
    dd 0xbf0c8814    ; 04aa8: s_bitcmp0_b32 s20, 8
    dd 0xcf249080, 0x13080080, 0x09130908    ; 04aac: v_dual_cndmask_b32 v8, 0, v8, s19 :: v_dual_cndmask_b32 v9, 0, v9, s19
    dd 0xd501000a, 0x004e1480    ; 04ab8: v_cndmask_b32_e64 v10, 0, v10, s19
    dd 0x981380c1    ; 04ac0: s_cselect_b32 s19, -1, 0
    dd 0xbf870099    ; 04ac4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249080, 0x13040080, 0x05130504    ; 04ac8: v_dual_cndmask_b32 v4, 0, v4, s19 :: v_dual_cndmask_b32 v5, 0, v5, s19
    dd 0xcf250080, 0x13060108, 0x04000406    ; 04ad4: v_dual_cndmask_b32 v6, 0, v6, s19 :: v_dual_add_nc_u32 v4, v8, v4
    dd 0xbf870111    ; 04ae0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf410109, 0x0005010a, 0x06000605    ; 04ae4: v_dual_add_nc_u32 v5, v9, v5 :: v_dual_add_nc_u32 v6, v10, v6
    dd 0xd6550004, 0x04421904    ; 04af0: v_add3_u32 v4, v4, v12, v16
    dd 0xbf870192    ; 04af8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6550005, 0x04461b05    ; 04afc: v_add3_u32 v5, v5, v13, v17
    dd 0xd6550006, 0x044a1d06    ; 04b04: v_add3_u32 v6, v6, v14, v18
    dd 0xbf870003    ; 04b0c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x361208ff, 0x00ff00ff    ; 04b10: v_and_b32_e32 v9, 0xff00ff, v4
    dd 0xbe9300ff, 0x00ff00ff    ; 04b18: s_mov_b32 s19, 0xff00ff
    dd 0xbf870483    ; 04b20: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040013, 0x08400504    ; 04b24: v_dual_lshrrev_b32 v4, 8, v4 :: v_dual_bitop2_b32 v8, s19, v5 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04b30: s_mov_b32 s19, 0xff00ff
    dd 0xbf870009    ; 04b38: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00050013, 0x0a400605    ; 04b3c: v_dual_lshrrev_b32 v5, 8, v5 :: v_dual_bitop2_b32 v10, s19, v6 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04b48: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 04b50: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00060013, 0x0d400406    ; 04b54: v_dual_lshrrev_b32 v6, 8, v6 :: v_dual_bitop2_b32 v13, s19, v4 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04b60: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 04b68: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412108, 0x001b0013, 0x04400508    ; 04b6c: v_dual_add_nc_u32 v8, v8, v27 :: v_dual_bitop2_b32 v4, s19, v5 bitop3:0x40
    dd 0xbe9300ff, 0x00ff00ff    ; 04b78: s_mov_b32 s19, 0xff00ff
    dd 0xbf870482    ; 04b80: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41210a, 0x001c0013, 0x06400605    ; 04b84: v_dual_add_nc_u32 v5, v10, v28 :: v_dual_bitop2_b32 v6, s19, v6 bitop3:0x40
    dd 0xbf870192    ; 04b90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x361810ff, 0x000001ff    ; 04b94: v_and_b32_e32 v12, 0x1ff, v8
    dd 0x4a1c2904    ; 04b9c: v_add_nc_u32_e32 v14, v4, v20
    dd 0xbf8704a3    ; 04ba0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550090, 0x00080106, 0x11001510    ; 04ba4: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_add_nc_u32 v17, v6, v21
    dd 0xbe9300ff, 0x000001ff    ; 04bb0: s_mov_b32 s19, 0x1ff
    dd 0xcf552090, 0x00050013, 0x12400514    ; 04bb8: v_dual_lshrrev_b32 v20, 16, v5 :: v_dual_bitop2_b32 v18, s19, v5 bitop3:0x40
    dd 0xd6560004, 0x04792108    ; 04bc4: v_lshl_or_b32 v4, v8, 16, v30
    dd 0xd6570006, 0x0469ff08, 0x01ff0000    ; 04bcc: v_and_or_b32 v6, v8, 0x1ff0000, v26
    dd 0xd6560008, 0x047d2105    ; 04bd8: v_lshl_or_b32 v8, v5, 16, v31
    dd 0xd657000a, 0x0475ff05, 0x01ff0000    ; 04be0: v_and_or_b32 v10, v5, 0x1ff0000, v29
    dd 0xbe9300ff, 0x000001ff    ; 04bec: s_mov_b32 s19, 0x1ff
    dd 0xbf8704b9    ; 04bf4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x000c0013, 0x15400e05    ; 04bf8: v_dual_add_nc_u32 v5, 15, v12 :: v_dual_bitop2_b32 v21, s19, v14 bitop3:0x40
    dd 0xcf41508f, 0x00100090, 0x1b000e1a    ; 04c04: v_dual_add_nc_u32 v26, 15, v16 :: v_dual_lshrrev_b32 v27, 16, v14
    dd 0xbe9300ff, 0x000001ff    ; 04c10: s_mov_b32 s19, 0x1ff
    dd 0xcf41208f, 0x00120013, 0x1d40111c    ; 04c18: v_dual_add_nc_u32 v28, 15, v18 :: v_dual_bitop2_b32 v29, s19, v17 bitop3:0x40
    dd 0xcf41508f, 0x00140090, 0x1f00111e    ; 04c24: v_dual_add_nc_u32 v30, 15, v20 :: v_dual_lshrrev_b32 v31, 16, v17
    dd 0xd656000c, 0x0481210e    ; 04c30: v_lshl_or_b32 v12, v14, 16, v32
    dd 0xd6570010, 0x045dff0e, 0x01ff0000    ; 04c38: v_and_or_b32 v16, v14, 0x1ff0000, v23
    dd 0xd6560012, 0x04852111    ; 04c44: v_lshl_or_b32 v18, v17, 16, v33
    dd 0xd6570014, 0x0461ff11, 0x01ff0000    ; 04c4c: v_and_or_b32 v20, v17, 0x1ff0000, v24
    dd 0x320a0a84    ; 04c58: v_lshrrev_b32_e32 v5, 4, v5
    dd 0xcf41508f, 0x00150084, 0x11001a0e    ; 04c5c: v_dual_add_nc_u32 v14, 15, v21 :: v_dual_lshrrev_b32 v17, 4, v26
    dd 0xcf41508f, 0x001b0084, 0x17001c15    ; 04c68: v_dual_add_nc_u32 v21, 15, v27 :: v_dual_lshrrev_b32 v23, 4, v28
    dd 0xcf41508f, 0x001d0084, 0x1e001e18    ; 04c74: v_dual_add_nc_u32 v24, 15, v29 :: v_dual_lshrrev_b32 v30, 4, v30
    dd 0xbf870113    ; 04c80: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf41508f, 0x001f0084, 0x0e000e1a    ; 04c84: v_dual_add_nc_u32 v26, 15, v31 :: v_dual_lshrrev_b32 v14, 4, v14
    dd 0xcf555084, 0x00150084, 0x1b001815    ; 04c90: v_dual_lshrrev_b32 v21, 4, v21 :: v_dual_lshrrev_b32 v27, 4, v24
    dd 0xbfc00007    ; 04c9c: s_wait_loadcnt 0x7
    dd 0xbf870002    ; 04ca0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf549084, 0x001a0080, 0x1803031d    ; 04ca4: v_dual_lshrrev_b32 v29, 4, v26 :: v_dual_cndmask_b32 v24, 0, v3, s3
    dd 0xbfc00006    ; 04cb0: s_wait_loadcnt 0x6
    dd 0xd501001a, 0x00120e80    ; 04cb4: v_cndmask_b32_e64 v26, 0, v7, s4
    dd 0xbfc00005    ; 04cbc: s_wait_loadcnt 0x5
    dd 0xd501001c, 0x00161680    ; 04cc0: v_cndmask_b32_e64 v28, 0, v11, s5
    dd 0xbfc00003    ; 04cc8: s_wait_loadcnt 0x3
    dd 0xcf249080, 0x06130080, 0x2007261f    ; 04ccc: v_dual_cndmask_b32 v31, 0, v19, s6 :: v_dual_cndmask_b32 v32, 0, v38, s7
    dd 0xbfc00001    ; 04cd8: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x08270080, 0x22092821    ; 04cdc: v_dual_cndmask_b32 v33, 0, v39, s8 :: v_dual_cndmask_b32 v34, 0, v40, s9
    dd 0xbfc00000    ; 04ce8: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x0a290080, 0x030b0323    ; 04cec: v_dual_cndmask_b32 v35, 0, v41, s10 :: v_dual_cndmask_b32 v3, 0, v3, s11
    dd 0xd5010007, 0x00320e80    ; 04cf8: v_cndmask_b32_e64 v7, 0, v7, s12
    dd 0xd501000b, 0x00361680    ; 04d00: v_cndmask_b32_e64 v11, 0, v11, s13
    dd 0xcf249080, 0x0e130080, 0x260f2613    ; 04d08: v_dual_cndmask_b32 v19, 0, v19, s14 :: v_dual_cndmask_b32 v38, 0, v38, s15
    dd 0xcf249080, 0x10270080, 0x28112827    ; 04d14: v_dual_cndmask_b32 v39, 0, v39, s16 :: v_dual_cndmask_b32 v40, 0, v40, s17
    dd 0xcf250080, 0x1229011a, 0x18001829    ; 04d20: v_dual_cndmask_b32 v41, 0, v41, s18 :: v_dual_add_nc_u32 v24, v26, v24
    dd 0x4a060707    ; 04d2c: v_add_nc_u32_e32 v3, v7, v3
    dd 0xbf870112    ; 04d30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x047e3918    ; 04d34: v_add3_u32 v7, v24, v28, v31
    dd 0xd6550003, 0x044e1703    ; 04d3c: v_add3_u32 v3, v3, v11, v19
    dd 0xbf870112    ; 04d44: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x04864107    ; 04d48: v_add3_u32 v7, v7, v32, v33
    dd 0xd6550003, 0x049e4d03    ; 04d50: v_add3_u32 v3, v3, v38, v39
    dd 0xbf870112    ; 04d58: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550007, 0x048e4507    ; 04d5c: v_add3_u32 v7, v7, v34, v35
    dd 0xd6550003, 0x04a65103    ; 04d64: v_add3_u32 v3, v3, v40, v41
    dd 0xbf870112    ; 04d6c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36160eff, 0x00ff00ff    ; 04d70: v_and_b32_e32 v11, 0xff00ff, v7
    dd 0x362606ff, 0x00ff00ff    ; 04d78: v_and_b32_e32 v19, 0xff00ff, v3
    dd 0x32060688    ; 04d80: v_lshrrev_b32_e32 v3, 8, v3
    dd 0xbf870003    ; 04d84: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf550088, 0x0007010b, 0x0b001607    ; 04d88: v_dual_lshrrev_b32 v7, 8, v7 :: v_dual_add_nc_u32 v11, v11, v22
    dd 0xbe8300ff, 0x00ff00ff    ; 04d94: s_mov_b32 s3, 0xff00ff
    dd 0xbf870482    ; 04d9c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412113, 0x00090003, 0x03400309    ; 04da0: v_dual_add_nc_u32 v9, v19, v9 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xbf870192    ; 04dac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x360e0eff, 0x00ff00ff    ; 04db0: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0x362616ff, 0x000001ff    ; 04db8: v_and_b32_e32 v19, 0x1ff, v11
    dd 0xbf870213    ; 04dc0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x362c12ff, 0x000001ff    ; 04dc4: v_and_b32_e32 v22, 0x1ff, v9
    dd 0x4a061b03    ; 04dcc: v_add_nc_u32_e32 v3, v3, v13
    dd 0xbf870004    ; 04dd0: s_delay_alu instid0(VALU_DEP_4)
    dd 0x4a0e3307    ; 04dd4: v_add_nc_u32_e32 v7, v7, v25
    dd 0xcf555090, 0x00090090, 0x0b000b0d    ; 04dd8: v_dual_lshrrev_b32 v13, 16, v9 :: v_dual_lshrrev_b32 v11, 16, v11
    dd 0xbe8300ff, 0x000001ff    ; 04de4: s_mov_b32 s3, 0x1ff
    dd 0xbf870483    ; 04dec: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x00160003, 0x1a400319    ; 04df0: v_dual_add_nc_u32 v25, 15, v22 :: v_dual_bitop2_b32 v26, s3, v3 bitop3:0x40
    dd 0xbf870002    ; 04dfc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf550090, 0x0003008f, 0x0d000d1c    ; 04e00: v_dual_lshrrev_b32 v28, 16, v3 :: v_dual_add_nc_u32 v13, 15, v13
    dd 0xd6560016, 0x044d2109    ; 04e0c: v_lshl_or_b32 v22, v9, 16, v19
    dd 0x36260eff, 0x000001ff    ; 04e14: v_and_b32_e32 v19, 0x1ff, v7
    dd 0xd6570018, 0x042dff09, 0x01ff0000    ; 04e1c: v_and_or_b32 v24, v9, 0x1ff0000, v11
    dd 0xcf555090, 0x00070084, 0x09001907    ; 04e28: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_lshrrev_b32 v9, 4, v25
    dd 0xcf41508f, 0x001a0084, 0x0d000d0b    ; 04e34: v_dual_add_nc_u32 v11, 15, v26 :: v_dual_lshrrev_b32 v13, 4, v13
    dd 0x4a32388f    ; 04e40: v_add_nc_u32_e32 v25, 15, v28
    dd 0xd656001a, 0x044d2103    ; 04e44: v_lshl_or_b32 v26, v3, 16, v19
    dd 0xbf870194    ; 04e4c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd657001c, 0x041dff03, 0x01ff0000    ; 04e50: v_and_or_b32 v28, v3, 0x1ff0000, v7
    dd 0xcf555084, 0x000b0084, 0x07001903    ; 04e5c: v_dual_lshrrev_b32 v3, 4, v11 :: v_dual_lshrrev_b32 v7, 4, v25
    dd 0xbf870091    ; 04e68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a061303    ; 04e6c: v_add_nc_u32_e32 v3, v3, v9
    dd 0x4a161b03    ; 04e70: v_add_nc_u32_e32 v11, v3, v13
    dd 0xbf870091    ; 04e74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f0b    ; 04e78: v_add_nc_u32_e32 v7, v11, v7
    dd 0x4a1a0b07    ; 04e7c: v_add_nc_u32_e32 v13, v7, v5
    dd 0xbf870091    ; 04e80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1c1d0d    ; 04e84: v_add_nc_u32_e32 v14, v13, v14
    dd 0x4a22230e    ; 04e88: v_add_nc_u32_e32 v17, v14, v17
    dd 0xbf870091    ; 04e8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a262b11    ; 04e90: v_add_nc_u32_e32 v19, v17, v21
    dd 0x4a2a2f13    ; 04e94: v_add_nc_u32_e32 v21, v19, v23
    dd 0xbf870091    ; 04e98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a3e3715    ; 04e9c: v_add_nc_u32_e32 v31, v21, v27
    dd 0xd6550005, 0x04763d1f    ; 04ea0: v_add3_u32 v5, v31, v30, v29
    dd 0xbf870091    ; 04ea8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2e0afa, 0xff091105    ; 04eac: v_add_nc_u32_dpp v23, v5, v5 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091217    ; 04eb4: v_add_nc_u32_dpp v23, v23, v23 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04ebc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2e2efa, 0xff091417    ; 04ec0: v_add_nc_u32_dpp v23, v23, v23 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a2e2efa, 0xff091817    ; 04ec8: v_add_nc_u32_dpp v23, v23, v23 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04ed0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f17    ; 04ed4: v_readlane_b32 s3, v23, 15
    dd 0xd5010019, 0x01a80680    ; 04edc: v_cndmask_b32_e64 v25, 0, s3, vcc_lo
    dd 0xbf870091    ; 04ee4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a323317    ; 04ee8: v_add_nc_u32_e32 v25, v23, v25
    dd 0x4c2e0b19    ; 04eec: v_sub_nc_u32_e32 v23, v25, v5
    dd 0xd7600003, 0x02013f19    ; 04ef0: v_readlane_b32 s3, v25, 31
    dd 0xbf870002    ; 04ef8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf410117, 0x00090117, 0x1900031b    ; 04efc: v_dual_add_nc_u32 v27, v23, v9 :: v_dual_add_nc_u32 v25, v23, v3
    dd 0x4a3a1717    ; 04f08: v_add_nc_u32_e32 v29, v23, v11
    dd 0xcf410117, 0x00070117, 0x0d000d05    ; 04f0c: v_dual_add_nc_u32 v5, v23, v7 :: v_dual_add_nc_u32 v13, v23, v13
    dd 0xbf882f9f    ; 04f18: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x001a1625    ; 04f1c: ds_store_2addr_b64 v37, v[22:23], v[26:27] offset0:192 offset1:224
    dd 0x4a0e1d17    ; 04f24: v_add_nc_u32_e32 v7, v23, v14
    dd 0xbf882f9f    ; 04f28: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x001c182a    ; 04f2c: ds_store_2addr_b64 v42, v[24:25], v[28:29] offset1:32
    dd 0x4a222317    ; 04f34: v_add_nc_u32_e32 v17, v23, v17
    dd 0xbf882f9f    ; 04f38: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x000c042a    ; 04f3c: ds_store_2addr_b64 v42, v[4:5], v[12:13] offset0:64 offset1:96
    dd 0xcf410117, 0x00130117, 0x13001509    ; 04f44: v_dual_add_nc_u32 v9, v23, v19 :: v_dual_add_nc_u32 v19, v23, v21
    dd 0x4a163f17    ; 04f50: v_add_nc_u32_e32 v11, v23, v31
    dd 0xbf882f9f    ; 04f54: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x0010062a    ; 04f58: ds_store_2addr_b64 v42, v[6:7], v[16:17] offset0:128 offset1:160
    dd 0xbf881f9f    ; 04f60: s_wait_alu depctr_va_vdst(1)
    dd 0xd938e0c0, 0x0012082a    ; 04f64: ds_store_2addr_b64 v42, v[8:9], v[18:19] offset0:192 offset1:224
    dd 0x4a2a3d0b    ; 04f6c: v_add_nc_u32_e32 v21, v11, v30
    dd 0xbf880f9f    ; 04f70: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382000, 0x00140a24    ; 04f74: ds_store_2addr_b64 v36, v[10:11], v[20:21] offset1:32
    dd 0xbe842000    ; 04f7c: s_and_saveexec_b32 s4, s0
    dd 0xbfa5000b    ; 04f80: s_cbranch_execz 11
    dd 0xbf068036    ; 04f84: s_cmp_eq_u32 s54, 0
    dd 0x7e060280    ; 04f88: v_mov_b32_e32 v3, 0
    dd 0x980080c1    ; 04f8c: s_cselect_b32 s0, -1, 0
    dd 0x91057e2c    ; 04f90: s_and_not1_b32 s5, s44, exec_lo
    dd 0x8b007e00    ; 04f94: s_and_b32 s0, s0, exec_lo
    dd 0xbf88ff8f    ; 04f98: s_wait_alu depctr_vm_vsrc(3)
    dd 0x7e080203    ; 04f9c: v_mov_b32_e32 v4, s3
    dd 0x8c2c0005    ; 04fa0: s_or_b32 s44, s5, s0
    dd 0xbf880f9f    ; 04fa4: s_wait_alu depctr_va_vdst(0)
    dd 0xd834ba00, 0x00000403    ; 04fa8: ds_store_b32 v3, v4 offset:47616
    dd 0x8c7e047e    ; 04fb0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe80202c    ; 04fb4: s_and_saveexec_b32 s0, s44
    dd 0xbfa5000a    ; 04fb8: s_cbranch_execz 10
    dd 0xbf0b6303    ; 04fbc: s_cmp_le_u32 s3, s99
    dd 0xbf88ff83    ; 04fc0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 04fc4: v_mov_b32_e32 v3, 0
    dd 0x9803c103    ; 04fc8: s_cselect_b32 s3, s3, -1
    dd 0xbfc00003    ; 04fcc: s_wait_loadcnt 0x3
    dd 0x7e080203    ; 04fd0: v_mov_b32_e32 v4, s3
    dd 0xbf880f9f    ; 04fd4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068064, 0x02000000, 0x00000003    ; 04fd8: global_store_b32 v3, v4, s[100:101]
    dd 0xbfc50000    ; 04fe4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04fe8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbe802002    ; 04fec: s_and_saveexec_b32 s0, s2
    dd 0xbfa50011    ; 04ff0: s_cbranch_execz 17
    dd 0xbfc00003    ; 04ff4: s_wait_loadcnt 0x3
    dd 0xbf88ff83    ; 04ff8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350004, 0x0401fe36, 0x00000060    ; 04ffc: v_mad_u32 v4, s54, 0x60, v0
    dd 0x7e0a0280    ; 05008: v_mov_b32_e32 v5, 0
    dd 0xbf870091    ; 0500c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3e080882    ; 05010: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0x500c085a    ; 05014: v_add_nc_u64_e32 v[6:7], s[90:91], v[4:5]
    dd 0x5008085c    ; 05018: v_add_nc_u64_e32 v[4:5], s[92:93], v[4:5]
    dd 0xbf880f9f    ; 0501c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000006    ; 05020: global_store_b32 v[6:7], v2, off
    dd 0xee06807c, 0x07800000, 0x00000004    ; 0502c: global_store_b32 v[4:5], v15, off
    dd 0xbfc50000    ; 05038: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0503c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 05040: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05044: s_barrier_signal -1
    dd 0xbf88ff83    ; 05048: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 0504c: v_mov_b32_e32 v3, 0
    dd 0xbf94ffff    ; 05050: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 05054: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8ba00, 0x03000003    ; 05058: ds_load_b32 v3, v3 offset:47616
    dd 0xbfc60000    ; 05060: s_wait_dscnt 0x0
    dd 0x7e000503    ; 05064: v_readfirstlane_b32 s0, v3
    dd 0xbf0b6300    ; 05068: s_cmp_le_u32 s0, s99
    dd 0x980080c1    ; 0506c: s_cselect_b32 s0, -1, 0
    dd 0x8d01c101    ; 05070: s_xor_b32 s1, s1, -1
    dd 0xbf870499    ; 05074: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 05078: s_and_b32 s0, s1, s0
    dd 0xbe812000    ; 0507c: s_and_saveexec_b32 s1, s0
    dd 0xbfa51e6f    ; 05080: s_cbranch_execz 7791
    dd 0xbf88ff83    ; 05084: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0003, 0x0201ff02, 0x000000ab    ; 05088: v_mul_lo_u32 v3, v2, 0xab
    dd 0xbfc00001    ; 05094: s_wait_loadcnt 0x1
    dd 0xd635000c, 0x0401fe36, 0x00000060    ; 05098: v_mad_u32 v12, s54, 0x60, v0
    dd 0xbf870112    ; 050a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x3200068b    ; 050a8: v_lshrrev_b32_e32 v0, 11, v3
    dd 0xd72c0003, 0x0201ff0c, 0x00005556    ; 050ac: v_mul_lo_u32 v3, v12, 0x5556
    dd 0xbf870112    ; 050b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd60b0004, 0x0409ff00, 0x00fffff4    ; 050bc: v_mad_u32_u24 v4, v0, 0xfffff4, v2
    dd 0xcf455083, 0x00000091, 0x00000305    ; 050c8: v_dual_lshlrev_b32 v5, 3, v0 :: v_dual_lshrrev_b32 v0, 17, v3
    dd 0xbf870001    ; 050d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6460003, 0x04151104    ; 050d8: v_lshl_add_u32 v3, v4, 8, v5
    dd 0xbf880f9f    ; 050e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d8ae00, 0x06000003    ; 050e4: ds_load_b64 v[6:7], v3 offset:44544
    dd 0xbfc60000    ; 050ec: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 050f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36060cff, 0x0000ffff    ; 050f4: v_and_b32_e32 v3, 0xffff, v6
    dd 0xbf870091    ; 050fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020303    ; 05100: v_add_nc_u32_e32 v1, v3, v1
    dd 0xcf552084, 0x0001008f, 0x0d400103    ; 05104: v_dual_lshrrev_b32 v3, 4, v1 :: v_dual_bitop2_b32 v13, 15, v1 bitop3:0x40
    dd 0xbf870091    ; 05110: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a080f03    ; 05114: v_add_nc_u32_e32 v4, v3, v7
    dd 0xd6fa000a, 0x0179ff04, 0x000000d0    ; 05118: v_mad_nc_u64_u32 v[10:11], v4, 0xd0, s[94:95]
    dd 0xbe84007e    ; 05124: s_mov_b32 s4, exec_lo
    dd 0xbf870003    ; 05128: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7d941a80    ; 0512c: v_cmpx_eq_u32_e32 0, v13
    dd 0xbfa5006b    ; 05130: s_cbranch_execz 107
    dd 0xcf548090, 0x00060080, 0x05000003    ; 05134: v_dual_lshrrev_b32 v3, 16, v6 :: v_dual_mov_b32 v5, 0
    dd 0xbf870091    ; 05140: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c100303    ; 05144: v_sub_nc_u32_e32 v8, v3, v1
    dd 0x7c981090    ; 05148: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x26061090    ; 0514c: v_min_u32_e32 v3, 16, v8
    dd 0xbf880f9f    ; 05150: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 05154: global_store_b128 v[10:11], v[2:5], off
    dd 0xbfc50000    ; 05160: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 05164: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 05168: s_cbranch_execz 93
    dd 0x4a020683    ; 0516c: v_add_nc_u32_e32 v1, 3, v3
    dd 0xbf88ff83    ; 05170: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700a1    ; 05174: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360a029c    ; 05178: v_and_b32_e32 v5, 28, v1
    dd 0xbe80007e    ; 0517c: s_mov_b32 s0, exec_lo
    dd 0x7d920b03    ; 05180: v_cmpx_lt_u32_e32 v3, v5
    dd 0xbfa50022    ; 05184: s_cbranch_execz 34
    dd 0x4c020b03    ; 05188: v_sub_nc_u32_e32 v1, v3, v5
    dd 0x7c981090    ; 0518c: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e060280    ; 05190: v_mov_b32_e32 v3, 0
    dd 0xbe810080    ; 05194: s_mov_b32 s1, 0
    dd 0x02041090    ; 05198: v_cndmask_b32_e32 v2, 16, v8, vcc_lo
    dd 0xbf870091    ; 0519c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 051a0: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0006, 0x0409ff04, 0x000000d0    ; 051a4: v_mad_nc_u64_u32 v[6:7], v4, 0xd0, v[2:3]
    dd 0xbf870091    ; 051b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c5e    ; 051b4: v_add_nc_u64_e32 v[6:7], s[94:95], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 051b8: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 051c0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 051c4: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0xffffc006    ; 051c8: global_store_b32 v[6:7], v0, off offset:-64
    dd 0xee06807c, 0x01800000, 0x00000006    ; 051d4: global_store_b32 v[6:7], v3, off
    dd 0xee06807c, 0x01800000, 0x00004006    ; 051e0: global_store_b32 v[6:7], v3, off offset:64
    dd 0xbfc50000    ; 051ec: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 051f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 051f4: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0xd7000201, 0x02010301    ; 051f8: v_add_co_u32 v1, s2, v1, 1
    dd 0x8c010102    ; 05200: s_or_b32 s1, s2, s1
    dd 0xbf870009    ; 05204: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e017e    ; 05208: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 0520c: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 05210: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c980a90    ; 05214: v_cmp_gt_u32_e32 vcc_lo, 16, v5
    dd 0x8b7e6a7e    ; 05218: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 0521c: s_cbranch_execz 48
    dd 0xca200100, 0x010e0ac4    ; 05220: v_dual_mov_b32 v1, v0 :: v_dual_add_nc_u32 v14, -4, v5
    dd 0x7e040300    ; 05228: v_mov_b32_e32 v2, v0
    dd 0x7c981090    ; 0522c: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbfc00000    ; 05230: s_wait_loadcnt 0x0
    dd 0xcf208100, 0x00000080, 0x11000003    ; 05234: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v17, 0
    dd 0xbe800080    ; 05240: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 05244: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 05248: s_mov_b32 s1, s0
    dd 0x020a1090    ; 0524c: v_cndmask_b32_e32 v5, 16, v8, vcc_lo
    dd 0xbe820000    ; 05250: s_mov_b32 s2, s0
    dd 0xbe830000    ; 05254: s_mov_b32 s3, s0
    dd 0x7e103a02    ; 05258: v_mov_b64_e32 v[8:9], s[2:3]
    dd 0x7e0c3a00    ; 0525c: v_mov_b64_e32 v[6:7], s[0:1]
    dd 0xd6460005, 0x02310505    ; 05260: v_lshl_add_u32 v5, v5, 2, 12
    dd 0xbf870091    ; 05268: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36200aff, 0x000000f0    ; 0526c: v_and_b32_e32 v16, 0xf0, v5
    dd 0xd6fa0004, 0x0441ff04, 0x000000d0    ; 05274: v_mad_nc_u64_u32 v[4:5], v4, 0xd0, v[16:17]
    dd 0xbf870091    ; 05280: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5008085e    ; 05284: v_add_nc_u64_e32 v[4:5], s[94:95], v[4:5]
    dd 0x500808ff, 0x00000050    ; 05288: v_add_nc_u64_e32 v[4:5], 0x50, v[4:5]
    dd 0xbf880f9f    ; 05290: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 05294: s_clause 0x2
    dd 0xee07407c, 0x00000000, 0xffffc004    ; 05298: global_store_b128 v[4:5], v[0:3], off offset:-64
    dd 0xee07407c, 0x03000000, 0x00000004    ; 052a4: global_store_b128 v[4:5], v[6:9], off
    dd 0xee07407c, 0x03000000, 0x00004004    ; 052b0: global_store_b128 v[4:5], v[6:9], off offset:64
    dd 0xbfc50000    ; 052bc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 052c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080890    ; 052c4: v_add_nc_u64_e32 v[4:5], 16, v[4:5]
    dd 0x4a1c1c84    ; 052c8: v_add_nc_u32_e32 v14, 4, v14
    dd 0xbf8704a1    ; 052cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c921c8b    ; 052d0: v_cmp_lt_u32_e32 vcc_lo, 11, v14
    dd 0x8c00006a    ; 052d4: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 052d8: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 052dc: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 052e0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 052e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03021a82    ; 052e8: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v13
    dd 0xbf870001    ; 052f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004050a    ; 052f4: v_add_nc_u64_e32 v[2:3], v[10:11], v[2:3]
    dd 0xbf880f9f    ; 052f8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 052fc: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0x00001002    ; 05300: global_store_b32 v[2:3], v0, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005002    ; 0530c: global_store_b32 v[2:3], v15, off offset:80
    dd 0xee06807c, 0x06000000, 0x00009002    ; 05318: global_store_b32 v[2:3], v12, off offset:144
    dd 0xbfb60003    ; 05324: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 05328: s_endpgm
    dd 0xbf94fffd    ; 0532c: s_barrier_wait 0xfffd
    dd 0xbfb00000    ; 05330: s_endpgm
    dd 0xbf88ff83    ; 05334: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552085, 0x0000009f, 0x01400033    ; 05338: v_dual_lshrrev_b32 v51, 5, v0 :: v_dual_bitop2_b32 v1, 31, v0 bitop3:0x40
    dd 0xbf42f266    ; 05344: s_cmp_eq_f32 s102, 1.0
    dd 0xbe9c0060    ; 05348: s_mov_b32 s28, s96
    dd 0xbf870001    ; 0534c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf41001a, 0x00330018, 0x0200010c    ; 05350: v_dual_add_nc_u32 v12, s26, v51 :: v_dual_add_nc_u32 v2, s24, v1
    dd 0x160866ff, 0x000000c4    ; 0535c: v_mul_u32_u24_e32 v4, 0xc4, v51
    dd 0x980080c1    ; 05364: s_cselect_b32 s0, -1, 0
    dd 0xbe84007e    ; 05368: s_mov_b32 s4, exec_lo
    dd 0x7d881860    ; 0536c: v_cmpx_gt_i32_e32 s96, v12
    dd 0xbfa501a3    ; 05370: s_cbranch_execz 419
    dd 0x340a189f    ; 05374: v_ashrrev_i32_e32 v5, 31, v12
    dd 0xbe85007e    ; 05378: s_mov_b32 s5, exec_lo
    dd 0x7d880461    ; 0537c: v_cmpx_gt_i32_e32 s97, v2
    dd 0xbfa500ca    ; 05380: s_cbranch_execz 202
    dd 0xd6460003, 0x04110501    ; 05384: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 0538c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x06000003    ; 05390: ds_load_b32 v6, v3
    dd 0xd8d80c40, 0x07000003    ; 05398: ds_load_b32 v7, v3 offset:3136
    dd 0xd8d81880, 0x08000003    ; 053a0: ds_load_b32 v8, v3 offset:6272
    dd 0xd8d824c0, 0x09000003    ; 053a8: ds_load_b32 v9, v3 offset:9408
    dd 0xd8d83100, 0x0a000003    ; 053b0: ds_load_b32 v10, v3 offset:12544
    dd 0xd8d83d40, 0x0b000003    ; 053b8: ds_load_b32 v11, v3 offset:15680
    dd 0xd8d84980, 0x0d000003    ; 053c0: ds_load_b32 v13, v3 offset:18816
    dd 0xbf88ff83    ; 053c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d855c0, 0x03000003    ; 053cc: ds_load_b32 v3, v3 offset:21952
    dd 0xbfc60007    ; 053d4: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 053d8: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 053dc: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 053e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 053e4: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 053e8: s_wait_dscnt 0x5
    dd 0x060c1106    ; 053ec: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 053f0: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 053f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 053f8: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 053fc: s_wait_dscnt 0x3
    dd 0x060c1506    ; 05400: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 05404: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05408: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 0540c: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 05410: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 05414: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 05418: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0541c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05420: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 05424: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040ccc66    ; 05428: v_div_scale_f32 v6, null, s102, s102, v3
    dd 0xd6fc6a07, 0x040ccd03    ; 05430: v_div_scale_f32 v7, vcc_lo, v3, s102, v3
    dd 0xbf8702a2    ; 05438: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 0543c: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 05440: v_nop
    dd 0xd6130009, 0x23ca1106    ; 05444: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 0544c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 05450: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05454: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05458: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 0545c: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 05464: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05468: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 0546c: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 05474: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 0547c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040ccd06    ; 05480: v_div_fixup_f32 v6, v6, s102, v3
    dd 0xd5010006, 0x00020706    ; 05488: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 05490: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05494: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 05498: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 054a0: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 054a4: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 054b0: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 054bc: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 054c8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 054cc: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 054d0: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 054dc: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 054e0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 054e4: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 054f0: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 054f4: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 054f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 054fc: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05500: v_nop
    dd 0xd71c0003, 0x02021103    ; 05504: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 0550c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05510: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 05514: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 05520: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05524: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05528: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 05530: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 05534: s_cbranch_execz 30
    dd 0x060e06f2    ; 05538: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 0553c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 05540: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05548: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 05550: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 0555c: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 05564: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 05568: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 0556c: v_nop
    dd 0x10100eff, 0x3f317217    ; 05570: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 05578: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 05584: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 05588: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 05594: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 0559c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 055a0: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 055a4: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 055a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 055ac: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 055b0: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 055b4: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 055bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 055c0: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 055c4: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 055c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 055cc: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 055d0: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 055d4: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 055d8: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 055dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 055e0: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 055e4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x0200c30c    ; 055e8: v_mad_nc_u64_u32 v[8:9], v12, s97, 0
    dd 0x3406049f    ; 055f0: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 055f4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280cff, 0x0f800000    ; 055f8: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 05600: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xd6350009, 0x0424c305    ; 05608: v_mad_u32 v9, v5, s97, v9
    dd 0xbf870092    ; 05610: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02140f06    ; 05614: v_cndmask_b32_e32 v10, v6, v7, vcc_lo
    dd 0x7e16670a    ; 05618: v_sqrt_f32_e32 v11, v10
    dd 0xd47e0001, 0x0201ff0a, 0x00000260    ; 0561c: v_cmp_class_f32_e64 s1, v10, 0x260
    dd 0xbf870093    ; 05628: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x01590508    ; 0562c: v_lshl_add_u64 v[6:7], v[8:9], 2, s[86:87]
    dd 0xd6520006, 0x04190502    ; 05634: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xbf870095    ; 0563c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000b0081, 0x08000b03    ; 05640: v_dual_add_nc_u32 v3, -1, v11 :: v_dual_add_nc_u32 v8, 1, v11
    dd 0xcf4d3103, 0x0a0b1308, 0x0d0a0b09    ; 0564c: v_dual_fma_f32 v9, -v3, v11, v10 :: v_dual_fma_f32 v13, -v8, v11, v10
    dd 0xbf870111    ; 05658: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160002, 0x02021280    ; 0565c: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xd4110003, 0x02021a80    ; 05664: v_cmp_lt_f32_e64 s3, 0, v13
    dd 0xbf870092    ; 0566c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a070b    ; 05670: v_cndmask_b32_e64 v3, v11, v3, s2
    dd 0xd5010003, 0x000e1103    ; 05678: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0xbf870091    ; 05680: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101006ff, 0x37800000    ; 05684: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0x02061103    ; 0568c: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xbf870001    ; 05690: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x00061503    ; 05694: v_cndmask_b32_e64 v3, v3, v10, s1
    dd 0xbf880f9f    ; 0569c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000006    ; 056a0: global_store_b32 v[6:7], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 056ac: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 056b0: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 056b4: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 056b8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d0    ; 056bc: s_cbranch_execz 208
    dd 0xbf88ff83    ; 056c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 056c4: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 056c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c880661    ; 056cc: v_cmp_gt_i32_e32 vcc_lo, s97, v3
    dd 0x8b7e6a7e    ; 056d0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500ca    ; 056d4: s_cbranch_execz 202
    dd 0xd6460003, 0x04110501    ; 056d8: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 056e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80080, 0x06000003    ; 056e4: ds_load_b32 v6, v3 offset:128
    dd 0xd8d80cc0, 0x07000003    ; 056ec: ds_load_b32 v7, v3 offset:3264
    dd 0xd8d81900, 0x08000003    ; 056f4: ds_load_b32 v8, v3 offset:6400
    dd 0xd8d82540, 0x09000003    ; 056fc: ds_load_b32 v9, v3 offset:9536
    dd 0xd8d83180, 0x0a000003    ; 05704: ds_load_b32 v10, v3 offset:12672
    dd 0xd8d83dc0, 0x0b000003    ; 0570c: ds_load_b32 v11, v3 offset:15808
    dd 0xd8d84a00, 0x0d000003    ; 05714: ds_load_b32 v13, v3 offset:18944
    dd 0xbf88ff83    ; 0571c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85640, 0x03000003    ; 05720: ds_load_b32 v3, v3 offset:22080
    dd 0xbfc60007    ; 05728: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 0572c: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 05730: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05734: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 05738: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 0573c: s_wait_dscnt 0x5
    dd 0x060c1106    ; 05740: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 05744: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05748: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 0574c: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 05750: s_wait_dscnt 0x3
    dd 0x060c1506    ; 05754: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 05758: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 0575c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 05760: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 05764: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 05768: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 0576c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05770: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05774: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 05778: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040ccc66    ; 0577c: v_div_scale_f32 v6, null, s102, s102, v3
    dd 0xd6fc6a07, 0x040ccd03    ; 05784: v_div_scale_f32 v7, vcc_lo, v3, s102, v3
    dd 0xbf8702a2    ; 0578c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 05790: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 05794: v_nop
    dd 0xd6130009, 0x23ca1106    ; 05798: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 057a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 057a4: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 057a8: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 057ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 057b0: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 057b8: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 057bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 057c0: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 057c8: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 057d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040ccd06    ; 057d4: v_div_fixup_f32 v6, v6, s102, v3
    dd 0xd5010006, 0x00020706    ; 057dc: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 057e4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 057e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 057ec: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 057f4: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 057f8: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 05804: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 05810: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 0581c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05820: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 05824: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 05830: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 05834: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 05838: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 05844: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 05848: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 0584c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05850: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05854: v_nop
    dd 0xd71c0003, 0x02021103    ; 05858: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05860: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05864: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 05868: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 05874: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05878: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 0587c: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 05884: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 05888: s_cbranch_execz 30
    dd 0x060e06f2    ; 0588c: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05890: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 05894: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 0589c: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 058a4: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 058b0: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 058b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 058bc: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 058c0: v_nop
    dd 0x10100eff, 0x3f317217    ; 058c4: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 058cc: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 058d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 058dc: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 058e8: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 058f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 058f4: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 058f8: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 058fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 05900: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 05904: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 05908: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05910: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 05914: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 05918: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 0591c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05920: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 05924: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 05928: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 0592c: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 05930: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 05934: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 05938: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x0200c30c    ; 0593c: v_mad_nc_u64_u32 v[8:9], v12, s97, 0
    dd 0x3406049f    ; 05944: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 05948: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280cff, 0x0f800000    ; 0594c: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 05954: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xd6350009, 0x0424c305    ; 0595c: v_mad_u32 v9, v5, s97, v9
    dd 0xbf870092    ; 05964: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0f06    ; 05968: v_cndmask_b32_e32 v5, v6, v7, vcc_lo
    dd 0x7e146705    ; 0596c: v_sqrt_f32_e32 v10, v5
    dd 0xd47e0001, 0x0201ff05, 0x00000260    ; 05970: v_cmp_class_f32_e64 s1, v5, 0x260
    dd 0xbf870093    ; 0597c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x01590508    ; 05980: v_lshl_add_u64 v[6:7], v[8:9], 2, s[86:87]
    dd 0xd6520006, 0x04190502    ; 05988: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xbf870095    ; 05990: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x08000a03    ; 05994: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v8, 1, v10
    dd 0xcf4d3103, 0x050a1308, 0x0b050a09    ; 059a0: v_dual_fma_f32 v9, -v3, v10, v5 :: v_dual_fma_f32 v11, -v8, v10, v5
    dd 0xbf870111    ; 059ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160002, 0x02021280    ; 059b0: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xd4110003, 0x02021680    ; 059b8: v_cmp_lt_f32_e64 s3, 0, v11
    dd 0xbf870092    ; 059c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a070a    ; 059c4: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xd5010003, 0x000e1103    ; 059cc: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0xbf870091    ; 059d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101006ff, 0x37800000    ; 059d8: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0x02061103    ; 059e0: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xbf870001    ; 059e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x00060b03    ; 059e8: v_cndmask_b32_e64 v3, v3, v5, s1
    dd 0xbf880f9f    ; 059f0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00008006    ; 059f4: global_store_b32 v[6:7], v3, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 05a00: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 05a04: s_or_b32 exec_lo, exec_lo, s4
    dd 0x4a0a1888    ; 05a08: v_add_nc_u32_e32 v5, 8, v12
    dd 0xbe84007e    ; 05a0c: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 05a10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d880a60    ; 05a14: v_cmpx_gt_i32_e32 s96, v5
    dd 0xbfa501a5    ; 05a18: s_cbranch_execz 421
    dd 0xbf88ff83    ; 05a1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x340c0a9f    ; 05a20: v_ashrrev_i32_e32 v6, 31, v5
    dd 0xbe85007e    ; 05a24: s_mov_b32 s5, exec_lo
    dd 0x7d880461    ; 05a28: v_cmpx_gt_i32_e32 s97, v2
    dd 0xbfa500cb    ; 05a2c: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 05a30: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 05a38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80620, 0x07000003    ; 05a3c: ds_load_b32 v7, v3 offset:1568
    dd 0xd8d81260, 0x08000003    ; 05a44: ds_load_b32 v8, v3 offset:4704
    dd 0xd8d81ea0, 0x09000003    ; 05a4c: ds_load_b32 v9, v3 offset:7840
    dd 0xd8d82ae0, 0x0a000003    ; 05a54: ds_load_b32 v10, v3 offset:10976
    dd 0xd8d83720, 0x0b000003    ; 05a5c: ds_load_b32 v11, v3 offset:14112
    dd 0xd8d84360, 0x0d000003    ; 05a64: ds_load_b32 v13, v3 offset:17248
    dd 0xd8d84fa0, 0x0e000003    ; 05a6c: ds_load_b32 v14, v3 offset:20384
    dd 0xbf88ff83    ; 05a74: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85be0, 0x03000003    ; 05a78: ds_load_b32 v3, v3 offset:23520
    dd 0xbfc60007    ; 05a80: s_wait_dscnt 0x7
    dd 0x060e0e80    ; 05a84: v_add_f32_e32 v7, 0, v7
    dd 0xbfc60006    ; 05a88: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05a8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1107    ; 05a90: v_add_f32_e32 v7, v7, v8
    dd 0xbfc60005    ; 05a94: s_wait_dscnt 0x5
    dd 0x060e1307    ; 05a98: v_add_f32_e32 v7, v7, v9
    dd 0xbfc60004    ; 05a9c: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05aa0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1507    ; 05aa4: v_add_f32_e32 v7, v7, v10
    dd 0xbfc60003    ; 05aa8: s_wait_dscnt 0x3
    dd 0x060e1707    ; 05aac: v_add_f32_e32 v7, v7, v11
    dd 0xbfc60002    ; 05ab0: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05ab4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1b07    ; 05ab8: v_add_f32_e32 v7, v7, v13
    dd 0xbfc60001    ; 05abc: s_wait_dscnt 0x1
    dd 0x060e1d07    ; 05ac0: v_add_f32_e32 v7, v7, v14
    dd 0xbfc60000    ; 05ac4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05ac8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05acc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060707    ; 05ad0: v_add_f32_e32 v3, v7, v3
    dd 0xd6fc7c07, 0x040ccc66    ; 05ad4: v_div_scale_f32 v7, null, s102, s102, v3
    dd 0xd6fc6a08, 0x040ccd03    ; 05adc: v_div_scale_f32 v8, vcc_lo, v3, s102, v3
    dd 0xbf8702a2    ; 05ae4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e125507    ; 05ae8: v_rcp_f32_e32 v9, v7
    dd 0x7e000000    ; 05aec: v_nop
    dd 0xd613000a, 0x23ca1307    ; 05af0: v_fma_f32 v10, -v7, v9, 1.0
    dd 0xbf870091    ; 05af8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612130a    ; 05afc: v_fmac_f32_e32 v9, v10, v9
    dd 0x10141308    ; 05b00: v_mul_f32_e32 v10, v8, v9
    dd 0xbf870091    ; 05b04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x24221507    ; 05b08: v_fma_f32 v11, -v7, v10, v8
    dd 0x5614130b    ; 05b10: v_fmac_f32_e32 v10, v11, v9
    dd 0xbf870091    ; 05b14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x24221507    ; 05b18: v_fma_f32 v7, -v7, v10, v8
    dd 0xd6370007, 0x042a1307    ; 05b20: v_div_fmas_f32 v7, v7, v9, v10
    dd 0xbf870091    ; 05b28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270007, 0x040ccd07    ; 05b2c: v_div_fixup_f32 v7, v7, s102, v3
    dd 0xd5010007, 0x00020707    ; 05b34: v_cndmask_b32_e64 v7, v7, v3, s0
    dd 0xbe82007e    ; 05b3c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05b40: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0eff, 0x41a00000    ; 05b44: v_cmpx_nlt_f32_e32 0x41a00000, v7
    dd 0xbfa50050    ; 05b4c: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff07, 0xbfb8aa3b    ; 05b50: v_mul_f32_e64 v3, |v7|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff07, 0x42ce8ed0    ; 05b5c: v_cmp_ngt_f32_e64 vcc_lo, |v7|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff07, 0xc2b17218    ; 05b68: v_cmp_nlt_f32_e64 s1, |v7|, 0xc2b17218
    dd 0xbf870123    ; 05b74: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e124703    ; 05b78: v_rndne_f32_e32 v9, v3
    dd 0xd613010a, 0x840dff07, 0xbfb8aa3b    ; 05b7c: v_fma_f32 v10, |v7|, 0xbfb8aa3b, -v3
    dd 0x08061303    ; 05b88: v_sub_f32_e32 v3, v3, v9
    dd 0xbf870122    ; 05b8c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd613010a, 0x0429ff07, 0xb2a5705f    ; 05b90: v_fma_f32 v10, |v7|, 0xb2a5705f, v10
    dd 0x7e121109    ; 05b9c: v_cvt_i32_f32_e32 v9, v9
    dd 0x06061503    ; 05ba0: v_add_f32_e32 v3, v3, v10
    dd 0xbf8702a1    ; 05ba4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05ba8: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05bac: v_nop
    dd 0xd71c0003, 0x02021303    ; 05bb0: v_ldexp_f32 v3, v3, v9
    dd 0xbf870091    ; 05bb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05bbc: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 05bc0: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 05bcc: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05bd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05bd4: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 05bdc: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 05be0: s_cbranch_execz 30
    dd 0x061006f2    ; 05be4: v_add_f32_e32 v8, 1.0, v3
    dd 0xbf870131    ; 05be8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c2810ff, 0x00800000    ; 05bec: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v8
    dd 0xd5010009, 0x01a94080    ; 05bf4: v_cndmask_b32_e64 v9, 0, 32, vcc_lo
    dd 0xd501000a, 0x01a9fe80, 0x41b17218    ; 05bfc: v_cndmask_b32_e64 v10, 0, 0x41b17218, vcc_lo
    dd 0xd71c0008, 0x02021308    ; 05c08: v_ldexp_f32 v8, v8, v9
    dd 0xbf8702a1    ; 05c10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e104f08    ; 05c14: v_log_f32_e32 v8, v8
    dd 0x7e000000    ; 05c18: v_nop
    dd 0x101210ff, 0x3f317217    ; 05c1c: v_mul_f32_e32 v9, 0x3f317217, v8
    dd 0xd411016a, 0x0201ff08, 0x7f800000    ; 05c24: v_cmp_lt_f32_e64 vcc_lo, |v8|, 0x7f800000
    dd 0xbf870092    ; 05c30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x8425ff08, 0x3f317217    ; 05c34: v_fma_f32 v11, v8, 0x3f317217, -v9
    dd 0x58161708, 0x3377d1cf    ; 05c40: v_fmamk_f32 v11, v8, 0x3377d1cf, v11
    dd 0xbf870091    ; 05c48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06121709    ; 05c4c: v_add_f32_e32 v9, v9, v11
    dd 0x02101308    ; 05c50: v_cndmask_b32_e32 v8, v8, v9, vcc_lo
    dd 0xbf870001    ; 05c54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x08101508    ; 05c58: v_sub_f32_e32 v8, v8, v10
    dd 0xbe813001    ; 05c5c: s_and_not1_saveexec_b32 s1, s1
    dd 0x101006ff, 0xbeaaaaab    ; 05c60: v_mul_f32_e32 v8, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05c68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061010f0    ; 05c6c: v_add_f32_e32 v8, 0.5, v8
    dd 0x10101103    ; 05c70: v_mul_f32_e32 v8, v3, v8
    dd 0xbf870091    ; 05c74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x081010f2    ; 05c78: v_sub_f32_e32 v8, 1.0, v8
    dd 0x10101103    ; 05c7c: v_mul_f32_e32 v8, v3, v8
    dd 0x8c7e017e    ; 05c80: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060e80    ; 05c84: v_max_num_f32_e32 v3, 0, v7
    dd 0xbf870001    ; 05c88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060e1103    ; 05c8c: v_add_f32_e32 v7, v3, v8
    dd 0x8c7e027e    ; 05c90: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x0200c305    ; 05c94: v_mad_nc_u64_u32 v[8:9], v5, s97, 0
    dd 0x3406049f    ; 05c9c: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 05ca0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280eff, 0x0f800000    ; 05ca4: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v7
    dd 0x10140eff, 0x4f800000    ; 05cac: v_mul_f32_e32 v10, 0x4f800000, v7
    dd 0xd6350009, 0x0424c306    ; 05cb4: v_mad_u32 v9, v6, s97, v9
    dd 0xbf870092    ; 05cbc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020e1507    ; 05cc0: v_cndmask_b32_e32 v7, v7, v10, vcc_lo
    dd 0x7e146707    ; 05cc4: v_sqrt_f32_e32 v10, v7
    dd 0xd47e0001, 0x0201ff07, 0x00000260    ; 05cc8: v_cmp_class_f32_e64 s1, v7, 0x260
    dd 0xbf870093    ; 05cd4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520008, 0x01590508    ; 05cd8: v_lshl_add_u64 v[8:9], v[8:9], 2, s[86:87]
    dd 0xd6520008, 0x04210502    ; 05ce0: v_lshl_add_u64 v[8:9], v[2:3], 2, v[8:9]
    dd 0xbf870095    ; 05ce8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x0b000a03    ; 05cec: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v11, 1, v10
    dd 0xd613000d, 0x241e1503    ; 05cf8: v_fma_f32 v13, -v3, v10, v7
    dd 0xbf870112    ; 05d00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd613000e, 0x241e150b    ; 05d04: v_fma_f32 v14, -v11, v10, v7
    dd 0xd4160002, 0x02021a80    ; 05d0c: v_cmp_ge_f32_e64 s2, 0, v13
    dd 0xbf870112    ; 05d14: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021c80    ; 05d18: v_cmp_lt_f32_e64 s3, 0, v14
    dd 0xd5010003, 0x000a070a    ; 05d20: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xbf870091    ; 05d28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1703    ; 05d2c: v_cndmask_b32_e64 v3, v3, v11, s3
    dd 0x101406ff, 0x37800000    ; 05d34: v_mul_f32_e32 v10, 0x37800000, v3
    dd 0xbf870091    ; 05d3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061503    ; 05d40: v_cndmask_b32_e32 v3, v3, v10, vcc_lo
    dd 0xd5010003, 0x00060f03    ; 05d44: v_cndmask_b32_e64 v3, v3, v7, s1
    dd 0xbf880f9f    ; 05d4c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000008    ; 05d50: global_store_b32 v[8:9], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 05d5c: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 05d60: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 05d64: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 05d68: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d0    ; 05d6c: s_cbranch_execz 208
    dd 0xbf88ff83    ; 05d70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 05d74: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 05d78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c880661    ; 05d7c: v_cmp_gt_i32_e32 vcc_lo, s97, v3
    dd 0x8b7e6a7e    ; 05d80: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500ca    ; 05d84: s_cbranch_execz 202
    dd 0xd6460003, 0x04110501    ; 05d88: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 05d90: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d806a0, 0x04000003    ; 05d94: ds_load_b32 v4, v3 offset:1696
    dd 0xd8d812e0, 0x07000003    ; 05d9c: ds_load_b32 v7, v3 offset:4832
    dd 0xd8d81f20, 0x08000003    ; 05da4: ds_load_b32 v8, v3 offset:7968
    dd 0xd8d82b60, 0x09000003    ; 05dac: ds_load_b32 v9, v3 offset:11104
    dd 0xd8d837a0, 0x0a000003    ; 05db4: ds_load_b32 v10, v3 offset:14240
    dd 0xd8d843e0, 0x0b000003    ; 05dbc: ds_load_b32 v11, v3 offset:17376
    dd 0xd8d85020, 0x0d000003    ; 05dc4: ds_load_b32 v13, v3 offset:20512
    dd 0xbf88ff83    ; 05dcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85c60, 0x03000003    ; 05dd0: ds_load_b32 v3, v3 offset:23648
    dd 0xbfc60007    ; 05dd8: s_wait_dscnt 0x7
    dd 0x06080880    ; 05ddc: v_add_f32_e32 v4, 0, v4
    dd 0xbfc60006    ; 05de0: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05de4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080f04    ; 05de8: v_add_f32_e32 v4, v4, v7
    dd 0xbfc60005    ; 05dec: s_wait_dscnt 0x5
    dd 0x06081104    ; 05df0: v_add_f32_e32 v4, v4, v8
    dd 0xbfc60004    ; 05df4: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05df8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081304    ; 05dfc: v_add_f32_e32 v4, v4, v9
    dd 0xbfc60003    ; 05e00: s_wait_dscnt 0x3
    dd 0x06081504    ; 05e04: v_add_f32_e32 v4, v4, v10
    dd 0xbfc60002    ; 05e08: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05e0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081704    ; 05e10: v_add_f32_e32 v4, v4, v11
    dd 0xbfc60001    ; 05e14: s_wait_dscnt 0x1
    dd 0x06081b04    ; 05e18: v_add_f32_e32 v4, v4, v13
    dd 0xbfc60000    ; 05e1c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05e20: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 05e24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 05e28: v_add_f32_e32 v3, v4, v3
    dd 0xd6fc7c04, 0x040ccc66    ; 05e2c: v_div_scale_f32 v4, null, s102, s102, v3
    dd 0xd6fc6a07, 0x040ccd03    ; 05e34: v_div_scale_f32 v7, vcc_lo, v3, s102, v3
    dd 0xbf8702a2    ; 05e3c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105504    ; 05e40: v_rcp_f32_e32 v8, v4
    dd 0x7e000000    ; 05e44: v_nop
    dd 0xd6130009, 0x23ca1104    ; 05e48: v_fma_f32 v9, -v4, v8, 1.0
    dd 0xbf870091    ; 05e50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 05e54: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05e58: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05e5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1304    ; 05e60: v_fma_f32 v10, -v4, v9, v7
    dd 0x5612110a    ; 05e68: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05e6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x241e1304    ; 05e70: v_fma_f32 v4, -v4, v9, v7
    dd 0xd6370004, 0x04261104    ; 05e78: v_div_fmas_f32 v4, v4, v8, v9
    dd 0xbf870091    ; 05e80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270004, 0x040ccd04    ; 05e84: v_div_fixup_f32 v4, v4, s102, v3
    dd 0xd5010004, 0x00020704    ; 05e8c: v_cndmask_b32_e64 v4, v4, v3, s0
    dd 0xbe81007e    ; 05e94: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05e98: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c08ff, 0x41a00000    ; 05e9c: v_cmpx_nlt_f32_e32 0x41a00000, v4
    dd 0xbfa50050    ; 05ea4: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff04, 0xbfb8aa3b    ; 05ea8: v_mul_f32_e64 v3, |v4|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff04, 0x42ce8ed0    ; 05eb4: v_cmp_ngt_f32_e64 vcc_lo, |v4|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff04, 0xc2b17218    ; 05ec0: v_cmp_nlt_f32_e64 s0, |v4|, 0xc2b17218
    dd 0xbf870123    ; 05ecc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05ed0: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff04, 0xbfb8aa3b    ; 05ed4: v_fma_f32 v9, |v4|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 05ee0: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 05ee4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff04, 0xb2a5705f    ; 05ee8: v_fma_f32 v9, |v4|, 0xb2a5705f, v9
    dd 0x7e101108    ; 05ef4: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 05ef8: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 05efc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05f00: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05f04: v_nop
    dd 0xd71c0003, 0x02021103    ; 05f08: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05f10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05f14: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000206ff, 0x7f800000    ; 05f18: v_cndmask_b32_e64 v3, 0x7f800000, v3, s0
    dd 0xbe80007e    ; 05f24: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05f28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05f2c: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d00007e    ; 05f34: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001e    ; 05f38: s_cbranch_execz 30
    dd 0x060e06f2    ; 05f3c: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05f40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 05f44: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05f4c: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 05f54: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 05f60: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 05f68: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 05f6c: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 05f70: v_nop
    dd 0x10100eff, 0x3f317217    ; 05f74: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 05f7c: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 05f88: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 05f8c: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 05f98: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 05fa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 05fa4: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 05fa8: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 05fac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 05fb0: v_sub_f32_e32 v7, v7, v9
    dd 0xbe803000    ; 05fb4: s_and_not1_saveexec_b32 s0, s0
    dd 0x100e06ff, 0xbeaaaaab    ; 05fb8: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05fc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 05fc4: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 05fc8: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 05fcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05fd0: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 05fd4: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e007e    ; 05fd8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x2c060880    ; 05fdc: v_max_num_f32_e32 v3, 0, v4
    dd 0xbf870001    ; 05fe0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06080f03    ; 05fe4: v_add_f32_e32 v4, v3, v7
    dd 0x8c7e017e    ; 05fe8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6fa0008, 0x0200c305    ; 05fec: v_mad_nc_u64_u32 v[8:9], v5, s97, 0
    dd 0x3406049f    ; 05ff4: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 05ff8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c2808ff, 0x0f800000    ; 05ffc: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v4
    dd 0x100a08ff, 0x4f800000    ; 06004: v_mul_f32_e32 v5, 0x4f800000, v4
    dd 0xd6350009, 0x0424c306    ; 0600c: v_mad_u32 v9, v6, s97, v9
    dd 0xbf870092    ; 06014: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020c0b04    ; 06018: v_cndmask_b32_e32 v6, v4, v5, vcc_lo
    dd 0x7e0e6706    ; 0601c: v_sqrt_f32_e32 v7, v6
    dd 0xd47e0000, 0x0201ff06, 0x00000260    ; 06020: v_cmp_class_f32_e64 s0, v6, 0x260
    dd 0xbf870093    ; 0602c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01590508    ; 06030: v_lshl_add_u64 v[4:5], v[8:9], 2, s[86:87]
    dd 0xd6520002, 0x04110502    ; 06038: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870095    ; 06040: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00070081, 0x05000704    ; 06044: v_dual_add_nc_u32 v4, -1, v7 :: v_dual_add_nc_u32 v5, 1, v7
    dd 0xcf4d3104, 0x06071305, 0x09060708    ; 06050: v_dual_fma_f32 v8, -v4, v7, v6 :: v_dual_fma_f32 v9, -v5, v7, v6
    dd 0xbf870111    ; 0605c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160001, 0x02021080    ; 06060: v_cmp_ge_f32_e64 s1, 0, v8
    dd 0xd4110002, 0x02021280    ; 06068: v_cmp_lt_f32_e64 s2, 0, v9
    dd 0xbf870092    ; 06070: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00060907    ; 06074: v_cndmask_b32_e64 v4, v7, v4, s1
    dd 0xd5010004, 0x000a0b04    ; 0607c: v_cndmask_b32_e64 v4, v4, v5, s2
    dd 0xbf870091    ; 06084: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a08ff, 0x37800000    ; 06088: v_mul_f32_e32 v5, 0x37800000, v4
    dd 0x02080b04    ; 06090: v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    dd 0xbf870001    ; 06094: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x00020d04    ; 06098: v_cndmask_b32_e64 v4, v4, v6, s0
    dd 0xbf880f9f    ; 060a0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02080000, 0x00008002    ; 060a4: global_store_b32 v[2:3], v4, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 060b0: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 060b4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc10000    ; 060b8: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 060bc: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 060c0: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 060c8: s_barrier_wait 0xffff
    dd 0xbe812000    ; 060cc: s_and_saveexec_b32 s1, s0
    dd 0xbfa50014    ; 060d0: s_cbranch_execz 20
    dd 0xbf88ff83    ; 060d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020038, 0x0004b400    ; 060d8: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s56
    dd 0x8102c16b    ; 060e4: s_add_co_i32 s2, vcc_hi, -1
    dd 0xbf870009    ; 060e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080202    ; 060ec: v_mov_b32_e32 v4, s2
    dd 0xbf880f9f    ; 060f0: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc058, 0x02190003, 0x00000403    ; 060f4: global_atomic_inc_u32 v3, v3, v4, s[88:89] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 06100: s_wait_loadcnt 0x0
    dd 0x7c940602    ; 06104: v_cmp_eq_u32_e32 vcc_lo, s2, v3
    dd 0xbfc50000    ; 06108: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0610c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 06110: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 06118: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 0611c: ds_store_b32 v2, v3
    dd 0x8c7e017e    ; 06124: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 06128: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0612c: s_barrier_signal -1
    dd 0xbf88ff83    ; 06130: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 06134: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 0613c: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 06140: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 06144: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 0614c: s_wait_dscnt 0x0
    dd 0x7c940480    ; 06150: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa41a3a    ; 06154: s_cbranch_vccnz 6714
    dd 0xbfc00000    ; 06158: s_wait_loadcnt 0x0
    dd 0xbfc10000    ; 0615c: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 06160: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 0616c: s_wait_loadcnt 0x0
    dd 0xbf068662    ; 06170: s_cmp_eq_u32 s98, 6
    dd 0x980180c1    ; 06174: s_cselect_b32 s1, -1, 0
    dd 0xbf8704d9    ; 06178: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8b01012c    ; 0617c: s_and_b32 s1, s44, s1
    dd 0xbf06ff61, 0x00000080    ; 06180: s_cmp_eq_u32 s97, 0x80
    dd 0x980280c1    ; 06188: s_cselect_b32 s2, -1, 0
    dd 0xbf068362    ; 0618c: s_cmp_eq_u32 s98, 3
    dd 0x980380c1    ; 06190: s_cselect_b32 s3, -1, 0
    dd 0x8b020302    ; 06194: s_and_b32 s2, s2, s3
    dd 0xbf870499    ; 06198: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f1d0201    ; 0619c: s_nor_b32 s29, s1, s2
    dd 0x8b6a1d7e    ; 061a0: s_and_b32 vcc_lo, exec_lo, s29
    dd 0xbfa4123b    ; 061a4: s_cbranch_vccnz 4667
    dd 0xcf452082, 0x00010088, 0x34543335    ; 061a8: v_dual_lshlrev_b32 v53, 2, v1 :: v_dual_bitop2_b32 v52, 8, v51 bitop3:0x54
    dd 0x8b6a2b7e    ; 061b4: s_and_b32 vcc_lo, exec_lo, s43
    dd 0xbfa41540    ; 061b8: s_cbranch_vccnz 5440
    dd 0xbe8900c1    ; 061bc: s_mov_b32 s9, -1
    dd 0xbe980080    ; 061c0: s_mov_b32 s24, 0
    dd 0x8b6a097e    ; 061c4: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa30ac0    ; 061c8: s_cbranch_vccz 2752
    dd 0xbe99007e    ; 061cc: s_mov_b32 s25, exec_lo
    dd 0x7d886639    ; 061d0: v_cmpx_gt_i32_e32 s57, v51
    dd 0xbfa50abc    ; 061d4: s_cbranch_execz 2748
    dd 0xbf88ff83    ; 061d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03026a82    ; 061dc: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v53
    dd 0xd4440001, 0x02026839    ; 061e4: v_cmp_gt_i32_e64 s1, s57, v52
    dd 0x3a6c6ac0    ; 061ec: v_xor_b32_e32 v54, 64, v53
    dd 0xbf882f9f    ; 061f0: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c054, 0x00000022, 0x00040002    ; 061f4: global_load_b128 v[34:37], v2, s[84:85] offset:1024
    dd 0x50080456    ; 06200: v_add_nc_u64_e32 v[4:5], s[86:87], v[2:3]
    dd 0xbf850001    ; 06204: s_clause 0x1
    dd 0xee05c054, 0x0000001c, 0x00020002    ; 06208: global_load_b128 v[28:31], v2, s[84:85] offset:512
    dd 0xee05c054, 0x00000038, 0x00000002    ; 06214: global_load_b128 v[56:59], v2, s[84:85]
    dd 0xbfc50000    ; 06220: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06224: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00066880    ; 06228: v_cndmask_b32_e64 v2, 0, v52, s1
    dd 0xd6fb001a, 0x0411ff0c, 0x00000600    ; 06230: v_mad_nc_i64_i32 v[26:27], v12, 0x600, v[4:5]
    dd 0xbf870092    ; 0623c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a04041a    ; 06240: v_add_nc_u32_e32 v2, s26, v2
    dd 0xd6fb0020, 0x0411ff02, 0x00000600    ; 06244: v_mad_nc_i64_i32 v[32:33], v2, 0x600, v[4:5]
    dd 0xbf882f9f    ; 06250: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850002    ; 06254: s_clause 0x2
    dd 0xee05c07c, 0x00000016, 0x0004001a    ; 06258: global_load_b128 v[22:25], v[26:27], off offset:1024
    dd 0xee05c07c, 0x00000012, 0x0002001a    ; 06264: global_load_b128 v[18:21], v[26:27], off offset:512
    dd 0xee05c07c, 0x0000000e, 0x0000001a    ; 06270: global_load_b128 v[14:17], v[26:27], off
    dd 0xbf880f9f    ; 0627c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 06280: s_clause 0x2
    dd 0xee05c07c, 0x00000002, 0x00000020    ; 06284: global_load_b128 v[2:5], v[32:33], off
    dd 0xee05c07c, 0x00000006, 0x00020020    ; 06290: global_load_b128 v[6:9], v[32:33], off offset:512
    dd 0xee05c07c, 0x0000000a, 0x00040020    ; 0629c: global_load_b128 v[10:13], v[32:33], off offset:1024
    dd 0xbfc00005    ; 062a8: s_wait_loadcnt 0x5
    dd 0xcc294026, 0x1a024918    ; 062ac: v_pk_add_f32 v[38:39], v[24:25], v[36:37]
    dd 0xbfc00004    ; 062b4: s_wait_loadcnt 0x4
    dd 0xcc29402e, 0x1a023d14    ; 062b8: v_pk_add_f32 v[46:47], v[20:21], v[30:31]
    dd 0xbfc00003    ; 062c0: s_wait_loadcnt 0x3
    dd 0xcc29402a, 0x1a027510    ; 062c4: v_pk_add_f32 v[42:43], v[16:17], v[58:59]
    dd 0xcc294030, 0x1a023912    ; 062cc: v_pk_add_f32 v[48:49], v[18:19], v[28:29]
    dd 0xcc29402c, 0x1a02710e    ; 062d4: v_pk_add_f32 v[44:45], v[14:15], v[56:57]
    dd 0xcc294028, 0x1a024516    ; 062dc: v_pk_add_f32 v[40:41], v[22:23], v[34:35]
    dd 0xbfc00002    ; 062e4: s_wait_loadcnt 0x2
    dd 0xbfc50003    ; 062e8: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 062ec: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcc29401a, 0x1a027504    ; 062f0: v_pk_add_f32 v[26:27], v[4:5], v[58:59]
    dd 0xbfc00001    ; 062f8: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 062fc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06300: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc294020, 0x1a023d08    ; 06304: v_pk_add_f32 v[32:33], v[8:9], v[30:31]
    dd 0xcc29401e, 0x1a023906    ; 0630c: v_pk_add_f32 v[30:31], v[6:7], v[28:29]
    dd 0xcc29401c, 0x1a027102    ; 06314: v_pk_add_f32 v[28:29], v[2:3], v[56:57]
    dd 0xbfc00000    ; 0631c: s_wait_loadcnt 0x0
    dd 0xcc294024, 0x1a02490c    ; 06320: v_pk_add_f32 v[36:37], v[12:13], v[36:37]
    dd 0xcc294022, 0x1a02450a    ; 06328: v_pk_add_f32 v[34:35], v[10:11], v[34:35]
    dd 0xd62a0037, 0x04aa5b2c    ; 06330: v_max3_num_f32 v55, v44, v45, v42
    dd 0xd62a0038, 0x04ba6330    ; 06338: v_max3_num_f32 v56, v48, v49, v46
    dd 0xd62a0039, 0x049a5328    ; 06340: v_max3_num_f32 v57, v40, v41, v38
    dd 0xd62a003a, 0x046a3b1c    ; 06348: v_max3_num_f32 v58, v28, v29, v26
    dd 0xd62a003b, 0x04823f1e    ; 06350: v_max3_num_f32 v59, v30, v31, v32
    dd 0xd62a003c, 0x04924722    ; 06358: v_max3_num_f32 v60, v34, v35, v36
    dd 0xd62a0037, 0x04e25737    ; 06360: v_max3_num_f32 v55, v55, v43, v56
    dd 0xbf870113    ; 06368: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee373a    ; 0636c: v_max3_num_f32 v56, v58, v27, v59
    dd 0xd62a0037, 0x04e65f37    ; 06374: v_max3_num_f32 v55, v55, v47, v57
    dd 0xbf870092    ; 0637c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04f24338    ; 06380: v_max3_num_f32 v56, v56, v33, v60
    dd 0xcf28a137, 0x00270138, 0x3700253b    ; 06388: v_dual_max_num_f32 v59, v55, v39 :: v_dual_max_num_f32 v55, v56, v37
    dd 0xbf870111    ; 06394: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7002fa, 0xff01613b    ; 06398: v_mov_b32_dpp v56, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016137    ; 063a0: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 063a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c70713b    ; 063ac: v_max_num_f32_e32 v56, v59, v56
    dd 0x2c727337    ; 063b0: v_max_num_f32_e32 v57, v55, v57
    dd 0xbf870112    ; 063b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016238    ; 063b8: v_mov_b32_dpp v58, v56 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016239    ; 063c0: v_mov_b32_dpp v60, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 063c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 063cc: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0x7e7402fa, 0xff016438    ; 063d4: v_mov_b32_dpp v58, v56 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 063dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff016439    ; 063e0: v_mov_b32_dpp v60, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca947538, 0x38387939    ; 063e8: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf870111    ; 063f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016838    ; 063f4: v_mov_b32_dpp v58, v56 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016839    ; 063fc: v_mov_b32_dpp v60, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 06404: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 06408: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf880f9f    ; 06410: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003836    ; 06414: ds_bpermute_b32 v60, v54, v56
    dd 0xdacc0000, 0x3a003936    ; 0641c: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60001    ; 06424: s_wait_dscnt 0x1
    dd 0xbf88ff87    ; 06428: s_wait_alu depctr_vm_vsrc(1)
    dd 0x2c707938    ; 0642c: v_max_num_f32_e32 v56, v56, v60
    dd 0xbf870001    ; 06430: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x0202713b    ; 06434: v_cmp_eq_f32_e64 s13, v59, v56
    dd 0xd412000c, 0x02027127    ; 0643c: v_cmp_eq_f32_e64 s12, v39, v56
    dd 0xd412000b, 0x02027126    ; 06444: v_cmp_eq_f32_e64 s11, v38, v56
    dd 0xd412000a, 0x02027129    ; 0644c: v_cmp_eq_f32_e64 s10, v41, v56
    dd 0xd4120009, 0x02027128    ; 06454: v_cmp_eq_f32_e64 s9, v40, v56
    dd 0xd4120008, 0x0202712f    ; 0645c: v_cmp_eq_f32_e64 s8, v47, v56
    dd 0xd4120007, 0x0202712e    ; 06464: v_cmp_eq_f32_e64 s7, v46, v56
    dd 0xd4120006, 0x02027131    ; 0646c: v_cmp_eq_f32_e64 s6, v49, v56
    dd 0xd4120005, 0x02027130    ; 06474: v_cmp_eq_f32_e64 s5, v48, v56
    dd 0xd4120004, 0x0202712b    ; 0647c: v_cmp_eq_f32_e64 s4, v43, v56
    dd 0xd4120003, 0x0202712a    ; 06484: v_cmp_eq_f32_e64 s3, v42, v56
    dd 0xd4120002, 0x0202712d    ; 0648c: v_cmp_eq_f32_e64 s2, v45, v56
    dd 0x7c24712c    ; 06494: v_cmp_eq_f32_e32 vcc_lo, v44, v56
    dd 0xd5010038, 0x00311680    ; 06498: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 064a0: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 064a4: s_cmp_lg_u32 s13, 0
    dd 0x9823800f    ; 064a8: s_cselect_b32 s35, s15, 0
    dd 0xbf8704a1    ; 064ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 064b0: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 064b8: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 064bc: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 064c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 064c4: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 064cc: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 064d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 064d8: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 064e0: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 064e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 064ec: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 064f4: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 064fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 06500: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06508: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 06510: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 06514: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 0651c: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 06524: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06528: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 06534: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 0653c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 06540: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa2193f    ; 06548: s_cbranch_scc1 6463
    dd 0xbfc60000    ; 0654c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06550: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 06554: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xd760001b, 0x0200473b    ; 06560: v_readlane_b32 s27, v59, s35
    dd 0xbf870192    ; 06568: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4120017, 0x02027337    ; 0656c: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xd501003a, 0x002e313a    ; 06574: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 0657c: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06584: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 0658c: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06594: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 0659c: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 065a4: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 065ac: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 065b4: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 065bc: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 065c4: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 065cc: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 065d4: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 065dc: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 065e4: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 065ec: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 065f0: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 065f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 065f8: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 06600: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 06608: s_cselect_b32 s9, s10, 0
    dd 0x811ec117    ; 0660c: s_add_co_i32 s30, s23, -1
    dd 0xbf870112    ; 06610: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 06614: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 0661c: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b081e17    ; 06624: s_and_b32 s8, s23, s30
    dd 0xbf870112    ; 06628: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 0662c: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 06634: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 0663c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 06640: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 06648: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 06650: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 06654: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 0665c: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 06664: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 06668: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 06670: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 06678: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 0667c: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 06684: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 0668c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 06690: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 06698: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 066a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 066a4: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 066a8: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 066b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001f, 0x02004739    ; 066b4: v_readlane_b32 s31, v57, s35
    dd 0xd5010039, 0x0051033a    ; 066bc: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 066c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 066c8: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 066d0: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 066dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 066e0: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 066e8: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa218fc    ; 066f0: s_cbranch_scc1 6396
    dd 0xd501003b, 0x005a1b02    ; 066f4: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 066fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600022, 0x0200133a    ; 06700: v_readlane_b32 s34, v58, s9
    dd 0xd501003a, 0x002e193b    ; 06708: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 06710: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 06714: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 0671c: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 06724: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 06728: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 06730: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 06738: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 0673c: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 06744: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 0674c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 06750: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 06758: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 06760: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 06764: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 0676c: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 06774: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760001e, 0x0200133a    ; 06778: v_readlane_b32 s30, v58, s9
    dd 0xbe8d007e    ; 06780: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 06784: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 06788: s_cbranch_execz 71
    dd 0x7c9a7287    ; 0678c: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 06790: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 06798: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 067a0: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 067a8: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 067b0: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 067b8: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 067c0: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 067c8: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 067d0: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 067d8: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 067e0: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 067e8: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 067f0: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 067fc: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 06808: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 06814: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 06820: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 0682c: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 06838: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 06844: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 06850: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 0685c: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 06868: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 06874: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 0687c: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 06884: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 06888: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 06890: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 06898: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 0689c: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 068a4: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 068a8: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 068ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 068b0: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940223    ; 068b8: v_cmp_eq_u32_e32 vcc_lo, s35, v1
    dd 0xd44d0002, 0x02027080    ; 068bc: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 068c4: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 068cc: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 068d4: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 068dc: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 068e4: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 068ec: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 068f4: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 068fc: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 06904: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 0690c: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 06914: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 0691c: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 06928: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 06934: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 06940: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 0694c: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 06958: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 06964: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 06970: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 0697c: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 06988: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 06994: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 069a0: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 069a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 069ac: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 069b8: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 069c0: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 069c8: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 069d0: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 069d8: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 069e0: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 069e8: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 069f0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 069f4: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 069fc: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 06a04: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 06a08: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 06a10: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 06a14: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 06a1c: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 06a24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 06a28: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 06a30: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 06a38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 06a3c: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 06a44: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 06a4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 06a50: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 06a5c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 06a60: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 06a68: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06a70: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06a74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 06a78: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06a80: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 06a84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 06a88: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 06a90: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 06a94: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 06a98: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 06aa0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06aa4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 06aa8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 06aac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 06ab0: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 06ab8: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 06ac0: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 06ac8: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 06ad0: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 06ad8: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 06ae0: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 06ae8: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 06af0: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 06af8: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 06b00: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 06b08: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 06b10: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 06b14: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 06b1c: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 06b20: s_cmp_lg_u32 s13, 0
    dd 0x9827800f    ; 06b24: s_cselect_b32 s39, s15, 0
    dd 0xbf8704a1    ; 06b28: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 06b2c: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 06b34: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 06b38: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 06b3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 06b40: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 06b48: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 06b50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 06b54: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 06b5c: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 06b64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 06b68: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 06b70: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 06b78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 06b7c: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06b84: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 06b8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 06b90: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06b98: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 06ba0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06ba4: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 06bb0: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 06bb8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 06bbc: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa217ec    ; 06bc4: s_cbranch_scc1 6124
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 06bc8: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 06bd4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600025, 0x02004f3b    ; 06bd8: v_readlane_b32 s37, v59, s39
    dd 0xd4120017, 0x02027337    ; 06be0: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 06be8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 06bec: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 06bf4: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06bfc: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 06c04: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06c0c: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 06c14: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06c1c: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 06c24: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 06c2c: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 06c34: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 06c3c: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 06c44: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 06c4c: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 06c54: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 06c5c: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 06c64: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 06c68: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 06c6c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 06c70: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 06c78: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 06c80: s_cselect_b32 s9, s10, 0
    dd 0x8123c117    ; 06c84: s_add_co_i32 s35, s23, -1
    dd 0xbf870112    ; 06c88: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 06c8c: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 06c94: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082317    ; 06c9c: s_and_b32 s8, s23, s35
    dd 0xbf870112    ; 06ca0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 06ca4: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 06cac: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 06cb4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 06cb8: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 06cc0: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 06cc8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 06ccc: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 06cd4: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 06cdc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 06ce0: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 06ce8: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 06cf0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 06cf4: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 06cfc: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 06d04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 06d08: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 06d10: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 06d18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 06d1c: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 06d20: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 06d28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600024, 0x02004f39    ; 06d2c: v_readlane_b32 s36, v57, s39
    dd 0xd5010039, 0x0051033a    ; 06d34: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 06d3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 06d40: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 06d48: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 06d54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 06d58: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 06d60: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa217aa    ; 06d68: s_cbranch_scc1 6058
    dd 0xd501003b, 0x005a1b02    ; 06d6c: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 06d74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600026, 0x0200133a    ; 06d78: v_readlane_b32 s38, v58, s9
    dd 0xd501003a, 0x002e193b    ; 06d80: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 06d88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 06d8c: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 06d94: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 06d9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 06da0: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 06da8: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 06db0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 06db4: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 06dbc: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 06dc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 06dc8: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 06dd0: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 06dd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 06ddc: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 06de4: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 06dec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600023, 0x0200133a    ; 06df0: v_readlane_b32 s35, v58, s9
    dd 0xbe8d007e    ; 06df8: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 06dfc: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 06e00: s_cbranch_execz 71
    dd 0x7c9a7287    ; 06e04: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 06e08: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 06e10: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 06e18: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 06e20: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 06e28: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 06e30: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 06e38: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 06e40: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 06e48: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 06e50: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 06e58: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 06e60: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 06e68: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 06e74: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 06e80: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 06e8c: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 06e98: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 06ea4: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 06eb0: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 06ebc: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 06ec8: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 06ed4: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 06ee0: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 06eec: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 06ef4: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 06efc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 06f00: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 06f08: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 06f10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 06f14: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 06f1c: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 06f20: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 06f24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 06f28: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940227    ; 06f30: v_cmp_eq_u32_e32 vcc_lo, s39, v1
    dd 0xd44d0002, 0x02027080    ; 06f34: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 06f3c: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 06f44: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 06f4c: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 06f54: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 06f5c: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 06f64: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 06f6c: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 06f74: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 06f7c: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 06f84: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 06f8c: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 06f94: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 06fa0: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 06fac: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 06fb8: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 06fc4: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 06fd0: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 06fdc: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 06fe8: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 06ff4: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 07000: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 0700c: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 07018: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 07020: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 07024: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 07030: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 07038: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 07040: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 07048: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 07050: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 07058: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 07060: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 07068: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 0706c: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 07074: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 0707c: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 07080: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 07088: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 0708c: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 07094: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0709c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 070a0: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 070a8: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 070b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 070b4: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 070bc: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 070c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 070c8: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 070d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 070d8: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 070e0: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 070e8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 070ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 070f0: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 070f8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 070fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 07100: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07108: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0710c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07110: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07118: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0711c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07120: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 07124: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 07128: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 07130: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 07138: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 07140: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 07148: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 07150: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 07158: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 07160: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 07168: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 07170: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 07178: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 07180: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 07188: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 0718c: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 07194: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07198: s_cmp_lg_u32 s13, 0
    dd 0x982d800f    ; 0719c: s_cselect_b32 s45, s15, 0
    dd 0xbf8704a1    ; 071a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 071a4: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 071ac: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 071b0: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 071b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 071b8: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 071c0: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 071c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 071cc: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 071d4: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 071dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 071e0: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 071e8: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 071f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 071f4: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 071fc: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 07204: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 07208: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 07210: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 07218: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 0721c: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 07228: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07230: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 07234: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa2169a    ; 0723c: s_cbranch_scc1 5786
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 07240: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 0724c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600028, 0x02005b3b    ; 07250: v_readlane_b32 s40, v59, s45
    dd 0xd4120017, 0x02027337    ; 07258: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 07260: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 07264: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 0726c: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 07274: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 0727c: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 07284: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 0728c: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 07294: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 0729c: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 072a4: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 072ac: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 072b4: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 072bc: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 072c4: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 072cc: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 072d4: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 072dc: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 072e0: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 072e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 072e8: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 072f0: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 072f8: s_cselect_b32 s9, s10, 0
    dd 0x8127c117    ; 072fc: s_add_co_i32 s39, s23, -1
    dd 0xbf870112    ; 07300: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 07304: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 0730c: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082717    ; 07314: s_and_b32 s8, s23, s39
    dd 0xbf870112    ; 07318: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 0731c: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 07324: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 0732c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 07330: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07338: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 07340: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 07344: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 0734c: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 07354: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07358: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07360: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07368: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 0736c: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 07374: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 0737c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 07380: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07388: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 07390: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07394: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07398: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 073a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600029, 0x02005b39    ; 073a4: v_readlane_b32 s41, v57, s45
    dd 0xd5010039, 0x0051033a    ; 073ac: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 073b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 073b8: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 073c0: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 073cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 073d0: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 073d8: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa21658    ; 073e0: s_cbranch_scc1 5720
    dd 0xd501003b, 0x005a1b02    ; 073e4: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 073ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002c, 0x0200133a    ; 073f0: v_readlane_b32 s44, v58, s9
    dd 0xd501003a, 0x002e193b    ; 073f8: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 07400: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 07404: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 0740c: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 07414: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07418: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07420: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07428: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 0742c: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 07434: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 0743c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 07440: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07448: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07450: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 07454: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 0745c: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 07464: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600027, 0x0200133a    ; 07468: v_readlane_b32 s39, v58, s9
    dd 0xbe8d007e    ; 07470: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07474: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07478: s_cbranch_execz 71
    dd 0x7c9a7287    ; 0747c: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 07480: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 07488: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 07490: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 07498: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 074a0: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 074a8: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 074b0: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 074b8: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 074c0: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 074c8: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 074d0: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 074d8: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 074e0: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 074ec: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 074f8: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 07504: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 07510: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 0751c: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 07528: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07534: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 07540: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 0754c: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 07558: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 07564: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 0756c: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 07574: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 07578: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 07580: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07588: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 0758c: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 07594: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07598: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 0759c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 075a0: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94022d    ; 075a8: v_cmp_eq_u32_e32 vcc_lo, s45, v1
    dd 0xd44d0002, 0x02027080    ; 075ac: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 075b4: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 075bc: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 075c4: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 075cc: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 075d4: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 075dc: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 075e4: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 075ec: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 075f4: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 075fc: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 07604: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 0760c: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 07618: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 07624: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 07630: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 0763c: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 07648: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 07654: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 07660: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 0766c: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 07678: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 07684: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 07690: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 07698: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x45003944    ; 0769c: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v69, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 076a8: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 076b0: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016245    ; 076b8: v_mov_b32_dpp v61, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 076c0: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 076c8: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x38388726    ; 076d0: v_dual_cndmask_b32 v56, v39, v68 :: v_dual_cndmask_b32 v57, v38, v67
    dd 0xca528529, 0x293a8328    ; 076d8: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v58, v40, v65
    dd 0xbf870233    ; 076e0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa5b2c    ; 076e4: v_max3_num_f32 v38, v44, v45, v42
    dd 0xd62a0027, 0x04ba6330    ; 076ec: v_max3_num_f32 v39, v48, v49, v46
    dd 0x2c507b45    ; 076f4: v_max_num_f32_e32 v40, v69, v61
    dd 0xd62a003b, 0x04e6533a    ; 076f8: v_max3_num_f32 v59, v58, v41, v57
    dd 0xbf870193    ; 07700: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x049e5726    ; 07704: v_max3_num_f32 v38, v38, v43, v39
    dd 0x7e4e02fa, 0xff016428    ; 0770c: v_mov_b32_dpp v39, v40 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 07714: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04ee5f26    ; 07718: v_max3_num_f32 v38, v38, v47, v59
    dd 0xca944f28, 0x27267126    ; 07720: v_dual_max_num_f32 v39, v40, v39 :: v_dual_max_num_f32 v38, v38, v56
    dd 0xbf870111    ; 07728: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e5002fa, 0xff016827    ; 0772c: v_mov_b32_dpp v40, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016126    ; 07734: v_mov_b32_dpp v59, v38 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 0773c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a127, 0x00280126, 0x3b003b27    ; 07740: v_dual_max_num_f32 v39, v39, v40 :: v_dual_max_num_f32 v59, v38, v59
    dd 0xbf880f9f    ; 0774c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x28002736    ; 07750: ds_bpermute_b32 v40, v54, v39
    dd 0x7e7802fa, 0xff01623b    ; 07758: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07760: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07764: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 07768: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07770: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07774: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 07778: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07780: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07784: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07788: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07790: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07794: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07798: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 0779c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027726    ; 077a0: v_cmp_eq_f32_e64 s13, v38, v59
    dd 0xd412000c, 0x02027738    ; 077a8: v_cmp_eq_f32_e64 s12, v56, v59
    dd 0xd412000b, 0x02027739    ; 077b0: v_cmp_eq_f32_e64 s11, v57, v59
    dd 0xd412000a, 0x02027729    ; 077b8: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x0202773a    ; 077c0: v_cmp_eq_f32_e64 s9, v58, v59
    dd 0xd4120008, 0x0202772f    ; 077c8: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 077d0: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 077d8: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 077e0: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 077e8: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 077f0: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 077f8: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 07800: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010026, 0x00311680    ; 07804: v_cndmask_b32_e64 v38, 0, 11, s12
    dd 0xbe8f080d    ; 0780c: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07810: s_cmp_lg_u32 s13, 0
    dd 0x9831800f    ; 07814: s_cselect_b32 s49, s15, 0
    dd 0xbf8704a1    ; 07818: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010026, 0x002d1526    ; 0781c: v_cndmask_b32_e64 v38, v38, 10, s11
    dd 0x810ec10d    ; 07824: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07828: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 0782c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00291326    ; 07830: v_cndmask_b32_e64 v38, v38, 9, s10
    dd 0xd5010026, 0x00251126    ; 07838: v_cndmask_b32_e64 v38, v38, 8, s9
    dd 0xbf870091    ; 07840: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00210f26    ; 07844: v_cndmask_b32_e64 v38, v38, 7, s8
    dd 0xd5010026, 0x001d0d26    ; 0784c: v_cndmask_b32_e64 v38, v38, 6, s7
    dd 0xbf870091    ; 07854: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00190b26    ; 07858: v_cndmask_b32_e64 v38, v38, 5, s6
    dd 0xd5010026, 0x00150926    ; 07860: v_cndmask_b32_e64 v38, v38, 4, s5
    dd 0xbf870091    ; 07868: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00110726    ; 0786c: v_cndmask_b32_e64 v38, v38, 3, s4
    dd 0xd5010026, 0x000d0526    ; 07874: v_cndmask_b32_e64 v38, v38, 2, s3
    dd 0xbf870091    ; 0787c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00090326    ; 07880: v_cndmask_b32_e64 v38, v38, 1, s2
    dd 0xd5010026, 0x01a90126    ; 07888: v_cndmask_b32_e64 v38, v38, 0, vcc_lo
    dd 0xbf870091    ; 07890: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00260083, 0x3c40263b    ; 07894: v_dual_lshlrev_b32 v59, 5, v38 :: v_dual_bitop2_b32 v60, 3, v38 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 078a0: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 078a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 078ac: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa21548    ; 078b4: s_cbranch_scc1 5448
    dd 0xcf289127, 0x0028010e, 0x280c1927    ; 078b8: v_dual_max_num_f32 v39, v39, v40 :: v_dual_cndmask_b32 v40, v14, v25, s12
    dd 0xbf870112    ; 078c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002e, 0x0200633b    ; 078c8: v_readlane_b32 s46, v59, s49
    dd 0xd4120017, 0x02024f37    ; 078d0: v_cmp_eq_f32_e64 s23, v55, v39
    dd 0xbf870003    ; 078d8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010028, 0x002e3128    ; 078dc: v_cndmask_b32_e64 v40, v40, v24, s11
    dd 0xd4120016, 0x02024f25    ; 078e4: v_cmp_eq_f32_e64 s22, v37, v39
    dd 0xd412000b, 0x02024f24    ; 078ec: v_cmp_eq_f32_e64 s11, v36, v39
    dd 0xd412000c, 0x02024f23    ; 078f4: v_cmp_eq_f32_e64 s12, v35, v39
    dd 0xd412000d, 0x02024f22    ; 078fc: v_cmp_eq_f32_e64 s13, v34, v39
    dd 0xd412000e, 0x02024f21    ; 07904: v_cmp_eq_f32_e64 s14, v33, v39
    dd 0xd412000f, 0x02024f20    ; 0790c: v_cmp_eq_f32_e64 s15, v32, v39
    dd 0xd4120010, 0x02024f1f    ; 07914: v_cmp_eq_f32_e64 s16, v31, v39
    dd 0xd4120011, 0x02024f1e    ; 0791c: v_cmp_eq_f32_e64 s17, v30, v39
    dd 0xd4120012, 0x02024f1b    ; 07924: v_cmp_eq_f32_e64 s18, v27, v39
    dd 0xd4120013, 0x02024f1a    ; 0792c: v_cmp_eq_f32_e64 s19, v26, v39
    dd 0xd4120014, 0x02024f1d    ; 07934: v_cmp_eq_f32_e64 s20, v29, v39
    dd 0xd4120015, 0x02024f1c    ; 0793c: v_cmp_eq_f32_e64 s21, v28, v39
    dd 0xd5010027, 0x002a2f28    ; 07944: v_cndmask_b32_e64 v39, v40, v23, s10
    dd 0xd5010028, 0x00591680    ; 0794c: v_cndmask_b32_e64 v40, 0, 11, s22
    dd 0xbe8a0817    ; 07954: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07958: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 0795c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00262d27    ; 07960: v_cndmask_b32_e64 v39, v39, v22, s9
    dd 0xd5010028, 0x002d1528    ; 07968: v_cndmask_b32_e64 v40, v40, 10, s11
    dd 0x9809800a    ; 07970: s_cselect_b32 s9, s10, 0
    dd 0x812dc117    ; 07974: s_add_co_i32 s45, s23, -1
    dd 0xbf870112    ; 07978: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00222b27    ; 0797c: v_cndmask_b32_e64 v39, v39, v21, s8
    dd 0xd5010028, 0x00311328    ; 07984: v_cndmask_b32_e64 v40, v40, 9, s12
    dd 0x8b082d17    ; 0798c: s_and_b32 s8, s23, s45
    dd 0xbf870112    ; 07990: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001e2927    ; 07994: v_cndmask_b32_e64 v39, v39, v20, s7
    dd 0xd5010028, 0x00351128    ; 0799c: v_cndmask_b32_e64 v40, v40, 8, s13
    dd 0xbf870112    ; 079a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001a2727    ; 079a8: v_cndmask_b32_e64 v39, v39, v19, s6
    dd 0xd5010028, 0x00390f28    ; 079b0: v_cndmask_b32_e64 v40, v40, 7, s14
    dd 0xbf870112    ; 079b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00162527    ; 079bc: v_cndmask_b32_e64 v39, v39, v18, s5
    dd 0xd5010028, 0x003d0d28    ; 079c4: v_cndmask_b32_e64 v40, v40, 6, s15
    dd 0xbf870112    ; 079cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00122327    ; 079d0: v_cndmask_b32_e64 v39, v39, v17, s4
    dd 0xd5010028, 0x00410b28    ; 079d8: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xbf870112    ; 079e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000e2127    ; 079e4: v_cndmask_b32_e64 v39, v39, v16, s3
    dd 0xd5010028, 0x00450928    ; 079ec: v_cndmask_b32_e64 v40, v40, 4, s17
    dd 0xbf870112    ; 079f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000a1f27    ; 079f8: v_cndmask_b32_e64 v39, v39, v15, s2
    dd 0xd5010028, 0x00490728    ; 07a00: v_cndmask_b32_e64 v40, v40, 3, s18
    dd 0xbf870112    ; 07a08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x024e1d27    ; 07a0c: v_cndmask_b32_e32 v39, v39, v14, vcc_lo
    dd 0xd5010028, 0x004d0528    ; 07a10: v_cndmask_b32_e64 v40, v40, 2, s19
    dd 0xbf870112    ; 07a18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002f, 0x02006327    ; 07a1c: v_readlane_b32 s47, v39, s49
    dd 0xd5010027, 0x00510328    ; 07a24: v_cndmask_b32_e64 v39, v40, 1, s20
    dd 0xbf870091    ; 07a2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010027, 0x00550127    ; 07a30: v_cndmask_b32_e64 v39, v39, 0, s21
    dd 0xcf452085, 0x00270083, 0x3b402728    ; 07a38: v_dual_lshlrev_b32 v40, 5, v39 :: v_dual_bitop2_b32 v59, 3, v39 bitop3:0x40
    dd 0xbf870091    ; 07a44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x365050ff, 0x7fffff80    ; 07a48: v_and_b32_e32 v40, 0x7fffff80, v40
    dd 0xd6580028, 0x04d6513b    ; 07a50: v_or3_b32 v40, v59, v40, v53
    dd 0xbfa21506    ; 07a58: s_cbranch_scc1 5382
    dd 0xd501003b, 0x005a1b02    ; 07a5c: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07a64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600030, 0x02001328    ; 07a68: v_readlane_b32 s48, v40, s9
    dd 0xd5010028, 0x002e193b    ; 07a70: v_cndmask_b32_e64 v40, v59, v12, s11
    dd 0xbf870091    ; 07a78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00321728    ; 07a7c: v_cndmask_b32_e64 v40, v40, v11, s12
    dd 0xd5010028, 0x00361528    ; 07a84: v_cndmask_b32_e64 v40, v40, v10, s13
    dd 0xbf870091    ; 07a8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x003a1328    ; 07a90: v_cndmask_b32_e64 v40, v40, v9, s14
    dd 0xd5010028, 0x003e1128    ; 07a98: v_cndmask_b32_e64 v40, v40, v8, s15
    dd 0xbf870091    ; 07aa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00420f28    ; 07aa4: v_cndmask_b32_e64 v40, v40, v7, s16
    dd 0xd5010028, 0x00460d28    ; 07aac: v_cndmask_b32_e64 v40, v40, v6, s17
    dd 0xbf870091    ; 07ab4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004a0b28    ; 07ab8: v_cndmask_b32_e64 v40, v40, v5, s18
    dd 0xd5010028, 0x004e0928    ; 07ac0: v_cndmask_b32_e64 v40, v40, v4, s19
    dd 0xbf870091    ; 07ac8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00520728    ; 07acc: v_cndmask_b32_e64 v40, v40, v3, s20
    dd 0xd5010028, 0x00560528    ; 07ad4: v_cndmask_b32_e64 v40, v40, v2, s21
    dd 0xbf870001    ; 07adc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760002d, 0x02001328    ; 07ae0: v_readlane_b32 s45, v40, s9
    dd 0xbe8d007e    ; 07ae8: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07aec: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07af0: s_cbranch_execz 71
    dd 0x7c9a4e87    ; 07af4: v_cmp_ne_u32_e32 vcc_lo, 7, v39
    dd 0xd44d0002, 0x02024e86    ; 07af8: v_cmp_ne_u32_e64 s2, 6, v39
    dd 0xd44d0003, 0x02024e85    ; 07b00: v_cmp_ne_u32_e64 s3, 5, v39
    dd 0xd44d0004, 0x02024e84    ; 07b08: v_cmp_ne_u32_e64 s4, 4, v39
    dd 0xd44d0005, 0x02024e83    ; 07b10: v_cmp_ne_u32_e64 s5, 3, v39
    dd 0xd44d0006, 0x02024e82    ; 07b18: v_cmp_ne_u32_e64 s6, 2, v39
    dd 0xd44d0007, 0x02024e81    ; 07b20: v_cmp_ne_u32_e64 s7, 1, v39
    dd 0xd44d0008, 0x02024e80    ; 07b28: v_cmp_ne_u32_e64 s8, 0, v39
    dd 0xd44d0009, 0x02024e8b    ; 07b30: v_cmp_ne_u32_e64 s9, 11, v39
    dd 0xd44d000a, 0x02024e8a    ; 07b38: v_cmp_ne_u32_e64 s10, 10, v39
    dd 0xd44d000b, 0x02024e89    ; 07b40: v_cmp_ne_u32_e64 s11, 9, v39
    dd 0xd44d000c, 0x02024e88    ; 07b48: v_cmp_ne_u32_e64 s12, 8, v39
    dd 0x024242ff, 0xff800000    ; 07b50: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 07b58: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 07b64: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 07b70: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 07b7c: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 07b88: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07b94: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 07ba0: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07bac: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 07bb8: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 07bc4: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 07bd0: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0027, 0x046a3b1c    ; 07bdc: v_max3_num_f32 v39, v28, v29, v26
    dd 0xd62a0028, 0x04823f1e    ; 07be4: v_max3_num_f32 v40, v30, v31, v32
    dd 0xbf870113    ; 07bec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0037, 0x04924722    ; 07bf0: v_max3_num_f32 v55, v34, v35, v36
    dd 0xd62a0027, 0x04a23727    ; 07bf8: v_max3_num_f32 v39, v39, v27, v40
    dd 0xbf870091    ; 07c00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04de4327    ; 07c04: v_max3_num_f32 v39, v39, v33, v55
    dd 0x2c6e4b27    ; 07c0c: v_max_num_f32_e32 v55, v39, v37
    dd 0x8c7e0d7e    ; 07c10: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07c14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e4e02fa, 0xff016137    ; 07c18: v_mov_b32_dpp v39, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940231    ; 07c20: v_cmp_eq_u32_e32 vcc_lo, s49, v1
    dd 0xd44d0002, 0x02024c80    ; 07c24: v_cmp_ne_u32_e64 s2, 0, v38
    dd 0xd44d0003, 0x02024c81    ; 07c2c: v_cmp_ne_u32_e64 s3, 1, v38
    dd 0xd44d0004, 0x02024c82    ; 07c34: v_cmp_ne_u32_e64 s4, 2, v38
    dd 0xd44d0005, 0x02024c83    ; 07c3c: v_cmp_ne_u32_e64 s5, 3, v38
    dd 0xd44d0006, 0x02024c84    ; 07c44: v_cmp_ne_u32_e64 s6, 4, v38
    dd 0xd44d0007, 0x02024c85    ; 07c4c: v_cmp_ne_u32_e64 s7, 5, v38
    dd 0xd44d0008, 0x02024c86    ; 07c54: v_cmp_ne_u32_e64 s8, 6, v38
    dd 0xd44d0009, 0x02024c87    ; 07c5c: v_cmp_ne_u32_e64 s9, 7, v38
    dd 0xd44d000a, 0x02024c88    ; 07c64: v_cmp_ne_u32_e64 s10, 8, v38
    dd 0xd44d000b, 0x02024c89    ; 07c6c: v_cmp_ne_u32_e64 s11, 9, v38
    dd 0xd44d000c, 0x02024c8a    ; 07c74: v_cmp_ne_u32_e64 s12, 10, v38
    dd 0xd44d000d, 0x02024c8b    ; 07c7c: v_cmp_ne_u32_e64 s13, 11, v38
    dd 0xd501003b, 0x000a58ff, 0xff800000    ; 07c84: v_cndmask_b32_e64 v59, 0xff800000, v44, s2
    dd 0xd501003c, 0x000e5aff, 0xff800000    ; 07c90: v_cndmask_b32_e64 v60, 0xff800000, v45, s3
    dd 0xd501003d, 0x001254ff, 0xff800000    ; 07c9c: v_cndmask_b32_e64 v61, 0xff800000, v42, s4
    dd 0xd501003e, 0x001656ff, 0xff800000    ; 07ca8: v_cndmask_b32_e64 v62, 0xff800000, v43, s5
    dd 0xd5010026, 0x001a60ff, 0xff800000    ; 07cb4: v_cndmask_b32_e64 v38, 0xff800000, v48, s6
    dd 0xd5010028, 0x001e62ff, 0xff800000    ; 07cc0: v_cndmask_b32_e64 v40, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 07ccc: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 07cd8: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a74ff, 0xff800000    ; 07ce4: v_cndmask_b32_e64 v65, 0xff800000, v58, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 07cf0: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x003272ff, 0xff800000    ; 07cfc: v_cndmask_b32_e64 v67, 0xff800000, v57, s12
    dd 0xbe8200ff, 0xff800000    ; 07d08: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 07d10: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d380137, 0x45002744    ; 07d14: v_dual_cndmask_b32 v68, s2, v56, s13 :: v_dual_max_num_f32 v69, v55, v39
    dd 0xcf24912f, 0x6a40012e, 0x276a3f2f    ; 07d20: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v39, v46, v63, vcc_lo
    dd 0xcf249131, 0x6a280130, 0x266a2628    ; 07d2c: v_dual_cndmask_b32 v40, v49, v40, vcc_lo :: v_dual_cndmask_b32 v38, v48, v38, vcc_lo
    dd 0x7e7e02fa, 0xff016245    ; 07d38: v_mov_b32_dpp v63, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca527d2b, 0x312a7b2a    ; 07d40: v_dual_cndmask_b32 v49, v43, v62 :: v_dual_cndmask_b32 v42, v42, v61
    dd 0xca52792d, 0x2b2c772c    ; 07d48: v_dual_cndmask_b32 v43, v45, v60 :: v_dual_cndmask_b32 v44, v44, v59
    dd 0xca528938, 0x2d2e8739    ; 07d50: v_dual_cndmask_b32 v45, v56, v68 :: v_dual_cndmask_b32 v46, v57, v67
    dd 0xca528529, 0x2930833a    ; 07d58: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v58, v65
    dd 0xbf870233    ; 07d60: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa572c    ; 07d64: v_max3_num_f32 v56, v44, v43, v42
    dd 0xd62a0039, 0x049e5126    ; 07d6c: v_max3_num_f32 v57, v38, v40, v39
    dd 0x2c747f45    ; 07d74: v_max_num_f32_e32 v58, v69, v63
    dd 0xd62a003b, 0x04ba5330    ; 07d78: v_max3_num_f32 v59, v48, v41, v46
    dd 0xbf870193    ; 07d80: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04e66338    ; 07d84: v_max3_num_f32 v56, v56, v49, v57
    dd 0x7e7202fa, 0xff01643a    ; 07d8c: v_mov_b32_dpp v57, v58 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 07d94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee5f38    ; 07d98: v_max3_num_f32 v56, v56, v47, v59
    dd 0x2c72733a    ; 07da0: v_max_num_f32_e32 v57, v58, v57
    dd 0xbf870112    ; 07da4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c705b38    ; 07da8: v_max_num_f32_e32 v56, v56, v45
    dd 0x7e7402fa, 0xff016839    ; 07dac: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 07db4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7602fa, 0xff016138    ; 07db8: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 07dc0: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 07dcc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 07dd0: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 07dd8: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 07de0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 07de4: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 07de8: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 07df0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 07df4: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 07df8: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 07e00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c76793b    ; 07e04: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07e08: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07e0c: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07e14: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07e18: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07e1c: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 07e20: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 07e24: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x0202772d    ; 07e2c: v_cmp_eq_f32_e64 s12, v45, v59
    dd 0xd412000b, 0x0202772e    ; 07e34: v_cmp_eq_f32_e64 s11, v46, v59
    dd 0xd412000a, 0x02027729    ; 07e3c: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027730    ; 07e44: v_cmp_eq_f32_e64 s9, v48, v59
    dd 0xd4120008, 0x0202772f    ; 07e4c: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x02027727    ; 07e54: v_cmp_eq_f32_e64 s7, v39, v59
    dd 0xd4120006, 0x02027728    ; 07e5c: v_cmp_eq_f32_e64 s6, v40, v59
    dd 0xd4120005, 0x02027726    ; 07e64: v_cmp_eq_f32_e64 s5, v38, v59
    dd 0xd4120004, 0x02027731    ; 07e6c: v_cmp_eq_f32_e64 s4, v49, v59
    dd 0xd4120003, 0x0202772a    ; 07e74: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772b    ; 07e7c: v_cmp_eq_f32_e64 s2, v43, v59
    dd 0x7c24772c    ; 07e84: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 07e88: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 07e90: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07e94: s_cmp_lg_u32 s13, 0
    dd 0x9835800f    ; 07e98: s_cselect_b32 s53, s15, 0
    dd 0xbf8704a1    ; 07e9c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 07ea0: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 07ea8: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07eac: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 07eb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 07eb4: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 07ebc: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 07ec4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 07ec8: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 07ed0: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 07ed8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 07edc: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 07ee4: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 07eec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 07ef0: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 07ef8: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 07f00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 07f04: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 07f0c: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 07f14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 07f18: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 07f24: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07f2c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 07f30: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa213f3    ; 07f38: s_cbranch_scc1 5107
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 07f3c: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 07f48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600032, 0x02006b3b    ; 07f4c: v_readlane_b32 s50, v59, s53
    dd 0xd4120017, 0x02027337    ; 07f54: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 07f5c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 07f60: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 07f68: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 07f70: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 07f78: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 07f80: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 07f88: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 07f90: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 07f98: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 07fa0: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 07fa8: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 07fb0: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 07fb8: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 07fc0: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 07fc8: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 07fd0: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 07fd8: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07fdc: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 07fe0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 07fe4: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 07fec: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 07ff4: s_cselect_b32 s9, s10, 0
    dd 0x8131c117    ; 07ff8: s_add_co_i32 s49, s23, -1
    dd 0xbf870112    ; 07ffc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 08000: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 08008: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b083117    ; 08010: s_and_b32 s8, s23, s49
    dd 0xbf870112    ; 08014: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 08018: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 08020: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 08028: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 0802c: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 08034: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 0803c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 08040: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 08048: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 08050: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 08054: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 0805c: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 08064: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 08068: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 08070: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 08078: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 0807c: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 08084: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 0808c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 08090: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 08094: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 0809c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600033, 0x02006b39    ; 080a0: v_readlane_b32 s51, v57, s53
    dd 0xd5010039, 0x0051033a    ; 080a8: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 080b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 080b4: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 080bc: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 080c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 080cc: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 080d4: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa213b1    ; 080dc: s_cbranch_scc1 5041
    dd 0xd501003b, 0x005a1b02    ; 080e0: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 080e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600034, 0x0200133a    ; 080ec: v_readlane_b32 s52, v58, s9
    dd 0xd501003a, 0x002e193b    ; 080f4: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 080fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 08100: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 08108: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 08110: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 08114: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 0811c: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 08124: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 08128: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 08130: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 08138: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 0813c: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 08144: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 0814c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 08150: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 08158: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 08160: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600031, 0x0200133a    ; 08164: v_readlane_b32 s49, v58, s9
    dd 0xbe8d007e    ; 0816c: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 08170: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 08174: s_cbranch_execz 71
    dd 0x7c9a7287    ; 08178: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027283    ; 0817c: v_cmp_ne_u32_e64 s2, 3, v57
    dd 0xd44d0003, 0x02027284    ; 08184: v_cmp_ne_u32_e64 s3, 4, v57
    dd 0xd44d0004, 0x02027285    ; 0818c: v_cmp_ne_u32_e64 s4, 5, v57
    dd 0xd44d0005, 0x02027286    ; 08194: v_cmp_ne_u32_e64 s5, 6, v57
    dd 0xd44d0006, 0x02027280    ; 0819c: v_cmp_ne_u32_e64 s6, 0, v57
    dd 0xd44d0007, 0x02027281    ; 081a4: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027282    ; 081ac: v_cmp_ne_u32_e64 s8, 2, v57
    dd 0xd44d0009, 0x0202728b    ; 081b4: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x02027288    ; 081bc: v_cmp_ne_u32_e64 s10, 8, v57
    dd 0xd44d000b, 0x02027289    ; 081c4: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x0202728a    ; 081cc: v_cmp_ne_u32_e64 s12, 10, v57
    dd 0x024242ff, 0xff800000    ; 081d4: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd501001b, 0x000a36ff, 0xff800000    ; 081dc: v_cndmask_b32_e64 v27, 0xff800000, v27, s2
    dd 0xd501001e, 0x000e3cff, 0xff800000    ; 081e8: v_cndmask_b32_e64 v30, 0xff800000, v30, s3
    dd 0xd501001f, 0x00123eff, 0xff800000    ; 081f4: v_cndmask_b32_e64 v31, 0xff800000, v31, s4
    dd 0xd5010020, 0x001640ff, 0xff800000    ; 08200: v_cndmask_b32_e64 v32, 0xff800000, v32, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 0820c: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 08218: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001a, 0x002234ff, 0xff800000    ; 08224: v_cndmask_b32_e64 v26, 0xff800000, v26, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 08230: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010022, 0x002a44ff, 0xff800000    ; 0823c: v_cndmask_b32_e64 v34, 0xff800000, v34, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 08248: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010024, 0x003248ff, 0xff800000    ; 08254: v_cndmask_b32_e64 v36, 0xff800000, v36, s12
    dd 0xd62a0037, 0x046a3b1c    ; 08260: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 08268: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 08270: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 08274: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 0827c: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 08284: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 08288: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 08290: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 08294: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 08298: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 0829c: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940235    ; 082a4: v_cmp_eq_u32_e32 vcc_lo, s53, v1
    dd 0xd44d0002, 0x02027080    ; 082a8: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 082b0: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 082b8: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027084    ; 082c0: v_cmp_ne_u32_e64 s5, 4, v56
    dd 0xd44d0006, 0x02027085    ; 082c8: v_cmp_ne_u32_e64 s6, 5, v56
    dd 0xd44d0007, 0x02027086    ; 082d0: v_cmp_ne_u32_e64 s7, 6, v56
    dd 0xd44d0008, 0x02027083    ; 082d8: v_cmp_ne_u32_e64 s8, 3, v56
    dd 0xd44d0009, 0x02027087    ; 082e0: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 082e8: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 082f0: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 082f8: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 08300: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 08308: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e56ff, 0xff800000    ; 08314: v_cndmask_b32_e64 v58, 0xff800000, v43, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 08320: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x00164cff, 0xff800000    ; 0832c: v_cndmask_b32_e64 v60, 0xff800000, v38, s5
    dd 0xd501003d, 0x001a50ff, 0xff800000    ; 08338: v_cndmask_b32_e64 v61, 0xff800000, v40, s6
    dd 0xd501003e, 0x001e4eff, 0xff800000    ; 08344: v_cndmask_b32_e64 v62, 0xff800000, v39, s7
    dd 0xd501003f, 0x002262ff, 0xff800000    ; 08350: v_cndmask_b32_e64 v63, 0xff800000, v49, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 0835c: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a60ff, 0xff800000    ; 08368: v_cndmask_b32_e64 v65, 0xff800000, v48, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 08374: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00325cff, 0xff800000    ; 08380: v_cndmask_b32_e64 v67, 0xff800000, v46, s12
    dd 0xd5010044, 0x00365aff, 0xff800000    ; 0838c: v_cndmask_b32_e64 v68, 0xff800000, v45, s13
    dd 0x2c727337    ; 08398: v_max_num_f32_e32 v57, v55, v57
    dd 0xcf24912f, 0x6a400131, 0x316a3f2f    ; 0839c: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v49, v49, v63, vcc_lo
    dd 0xcf249127, 0x6a3e0128, 0x286a3d3e    ; 083a8: v_dual_cndmask_b32 v62, v39, v62, vcc_lo :: v_dual_cndmask_b32 v40, v40, v61, vcc_lo
    dd 0xbf870003    ; 083b4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e4e02fa, 0xff016239    ; 083b8: v_mov_b32_dpp v39, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x02787926    ; 083c0: v_cndmask_b32_e32 v60, v38, v60, vcc_lo
    dd 0xca52772a, 0x2a2a752b    ; 083c4: v_dual_cndmask_b32 v42, v42, v59 :: v_dual_cndmask_b32 v43, v43, v58
    dd 0x0258712c    ; 083cc: v_cndmask_b32_e32 v44, v44, v56, vcc_lo
    dd 0xca52892d, 0x2d2e872e    ; 083d0: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v46, v46, v67
    dd 0xca528529, 0x29308330    ; 083d8: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v48, v65
    dd 0xbf870233    ; 083e0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa572c    ; 083e4: v_max3_num_f32 v38, v44, v43, v42
    dd 0xd62a0038, 0x04fa513c    ; 083ec: v_max3_num_f32 v56, v60, v40, v62
    dd 0x2c4e4f39    ; 083f4: v_max_num_f32_e32 v39, v57, v39
    dd 0xd62a0039, 0x04ba5330    ; 083f8: v_max3_num_f32 v57, v48, v41, v46
    dd 0xbf870193    ; 08400: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x04e26326    ; 08404: v_max3_num_f32 v38, v38, v49, v56
    dd 0x7e7002fa, 0xff016427    ; 0840c: v_mov_b32_dpp v56, v39 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 08414: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04e65f26    ; 08418: v_max3_num_f32 v38, v38, v47, v57
    dd 0xca947127, 0x27385b26    ; 08420: v_dual_max_num_f32 v39, v39, v56 :: v_dual_max_num_f32 v56, v38, v45
    dd 0xbf870111    ; 08428: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e4c02fa, 0xff016827    ; 0842c: v_mov_b32_dpp v38, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016138    ; 08434: v_mov_b32_dpp v57, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 0843c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca944d27, 0x26387338    ; 08440: v_dual_max_num_f32 v38, v39, v38 :: v_dual_max_num_f32 v57, v56, v57
    dd 0xbf880f9f    ; 08448: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x27002636    ; 0844c: ds_bpermute_b32 v39, v54, v38
    dd 0x7e7402fa, 0xff016239    ; 08454: v_mov_b32_dpp v58, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 0845c: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 08460: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016439    ; 08464: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 0846c: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 08470: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016839    ; 08474: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 0847c: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf880f9f    ; 08480: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 08484: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60000    ; 0848c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 08490: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c727539    ; 08494: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870001    ; 08498: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120003, 0x02027338    ; 0849c: v_cmp_eq_f32_e64 s3, v56, v57
    dd 0xd4120002, 0x0202732d    ; 084a4: v_cmp_eq_f32_e64 s2, v45, v57
    dd 0x7c24732e    ; 084ac: v_cmp_eq_f32_e32 vcc_lo, v46, v57
    dd 0xd4120016, 0x02027329    ; 084b0: v_cmp_eq_f32_e64 s22, v41, v57
    dd 0xd4120014, 0x02027330    ; 084b8: v_cmp_eq_f32_e64 s20, v48, v57
    dd 0xd4120013, 0x0202732f    ; 084c0: v_cmp_eq_f32_e64 s19, v47, v57
    dd 0xd4120011, 0x0202733e    ; 084c8: v_cmp_eq_f32_e64 s17, v62, v57
    dd 0xd4120010, 0x02027328    ; 084d0: v_cmp_eq_f32_e64 s16, v40, v57
    dd 0xd412000f, 0x0202733c    ; 084d8: v_cmp_eq_f32_e64 s15, v60, v57
    dd 0xd412000e, 0x02027331    ; 084e0: v_cmp_eq_f32_e64 s14, v49, v57
    dd 0xd412000c, 0x0202732a    ; 084e8: v_cmp_eq_f32_e64 s12, v42, v57
    dd 0xd412000b, 0x0202732b    ; 084f0: v_cmp_eq_f32_e64 s11, v43, v57
    dd 0xd4120006, 0x0202732c    ; 084f8: v_cmp_eq_f32_e64 s6, v44, v57
    dd 0xd5010028, 0x00091680    ; 08500: v_cndmask_b32_e64 v40, 0, 11, s2
    dd 0xbe850803    ; 08508: s_ctz_i32_b32 s5, s3
    dd 0xbf078003    ; 0850c: s_cmp_lg_u32 s3, 0
    dd 0x98368005    ; 08510: s_cselect_b32 s54, s5, 0
    dd 0xbf8704a1    ; 08514: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010028, 0x01a91528    ; 08518: v_cndmask_b32_e64 v40, v40, 10, vcc_lo
    dd 0x8104c103    ; 08520: s_add_co_i32 s4, s3, -1
    dd 0x8b040403    ; 08524: s_and_b32 s4, s3, s4
    dd 0xbf870091    ; 08528: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00591328    ; 0852c: v_cndmask_b32_e64 v40, v40, 9, s22
    dd 0xd5010028, 0x00511128    ; 08534: v_cndmask_b32_e64 v40, v40, 8, s20
    dd 0xbf870091    ; 0853c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004d0f28    ; 08540: v_cndmask_b32_e64 v40, v40, 7, s19
    dd 0xd5010028, 0x00450d28    ; 08548: v_cndmask_b32_e64 v40, v40, 6, s17
    dd 0xbf870091    ; 08550: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00410b28    ; 08554: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xd5010028, 0x003d0928    ; 0855c: v_cndmask_b32_e64 v40, v40, 4, s15
    dd 0xbf870091    ; 08564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00390728    ; 08568: v_cndmask_b32_e64 v40, v40, 3, s14
    dd 0xd5010028, 0x00310528    ; 08570: v_cndmask_b32_e64 v40, v40, 2, s12
    dd 0xbf870091    ; 08578: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x002d0328    ; 0857c: v_cndmask_b32_e64 v40, v40, 1, s11
    dd 0xd5010028, 0x00190128    ; 08584: v_cndmask_b32_e64 v40, v40, 0, s6
    dd 0xbf870091    ; 0858c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00280083, 0x28402829    ; 08590: v_dual_lshlrev_b32 v41, 5, v40 :: v_dual_bitop2_b32 v40, 3, v40 bitop3:0x40
    dd 0x365252ff, 0x7fffff80    ; 0859c: v_and_b32_e32 v41, 0x7fffff80, v41
    dd 0xbf870001    ; 085a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580028, 0x04d65328    ; 085a8: v_or3_b32 v40, v40, v41, v53
    dd 0xbfa212a1    ; 085b0: s_cbranch_scc1 4769
    dd 0x2c4c4f26    ; 085b4: v_max_num_f32_e32 v38, v38, v39
    dd 0xd5010019, 0x000a330e    ; 085b8: v_cndmask_b32_e64 v25, v14, v25, s2
    dd 0xbf870193    ; 085c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd7600035, 0x02006d28    ; 085c4: v_readlane_b32 s53, v40, s54
    dd 0xd4120017, 0x02024d37    ; 085cc: v_cmp_eq_f32_e64 s23, v55, v38
    dd 0xbf870003    ; 085d4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02303119    ; 085d8: v_cndmask_b32_e32 v24, v25, v24, vcc_lo
    dd 0xd4120015, 0x02024d25    ; 085dc: v_cmp_eq_f32_e64 s21, v37, v38
    dd 0xd4120012, 0x02024d24    ; 085e4: v_cmp_eq_f32_e64 s18, v36, v38
    dd 0xd412000d, 0x02024d23    ; 085ec: v_cmp_eq_f32_e64 s13, v35, v38
    dd 0xd412000a, 0x02024d22    ; 085f4: v_cmp_eq_f32_e64 s10, v34, v38
    dd 0xd4120009, 0x02024d21    ; 085fc: v_cmp_eq_f32_e64 s9, v33, v38
    dd 0xd4120008, 0x02024d20    ; 08604: v_cmp_eq_f32_e64 s8, v32, v38
    dd 0xd4120007, 0x02024d1f    ; 0860c: v_cmp_eq_f32_e64 s7, v31, v38
    dd 0x7c244d1e    ; 08614: v_cmp_eq_f32_e32 vcc_lo, v30, v38
    dd 0xd4120002, 0x02024d1b    ; 08618: v_cmp_eq_f32_e64 s2, v27, v38
    dd 0xd4120003, 0x02024d1a    ; 08620: v_cmp_eq_f32_e64 s3, v26, v38
    dd 0xd4120004, 0x02024d1d    ; 08628: v_cmp_eq_f32_e64 s4, v29, v38
    dd 0xd4120005, 0x02024d1c    ; 08630: v_cmp_eq_f32_e64 s5, v28, v38
    dd 0xd5010017, 0x005a2f18    ; 08638: v_cndmask_b32_e64 v23, v24, v23, s22
    dd 0xd5010018, 0x00551680    ; 08640: v_cndmask_b32_e64 v24, 0, 11, s21
    dd 0xbe960817    ; 08648: s_ctz_i32_b32 s22, s23
    dd 0xbf078017    ; 0864c: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 08650: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010016, 0x00522d17    ; 08654: v_cndmask_b32_e64 v22, v23, v22, s20
    dd 0xd5010017, 0x00491518    ; 0865c: v_cndmask_b32_e64 v23, v24, 10, s18
    dd 0x98148016    ; 08664: s_cselect_b32 s20, s22, 0
    dd 0x8137c117    ; 08668: s_add_co_i32 s55, s23, -1
    dd 0xbf870112    ; 0866c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010015, 0x004e2b16    ; 08670: v_cndmask_b32_e64 v21, v22, v21, s19
    dd 0xd5010016, 0x00351317    ; 08678: v_cndmask_b32_e64 v22, v23, 9, s13
    dd 0x8b133717    ; 08680: s_and_b32 s19, s23, s55
    dd 0xbf870112    ; 08684: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010014, 0x00462915    ; 08688: v_cndmask_b32_e64 v20, v21, v20, s17
    dd 0xd5010015, 0x00291116    ; 08690: v_cndmask_b32_e64 v21, v22, 8, s10
    dd 0xbf870112    ; 08698: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010013, 0x00422714    ; 0869c: v_cndmask_b32_e64 v19, v20, v19, s16
    dd 0xd5010014, 0x00250f15    ; 086a4: v_cndmask_b32_e64 v20, v21, 7, s9
    dd 0xbf870112    ; 086ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010012, 0x003e2513    ; 086b0: v_cndmask_b32_e64 v18, v19, v18, s15
    dd 0xd5010013, 0x00210d14    ; 086b8: v_cndmask_b32_e64 v19, v20, 6, s8
    dd 0xbf870112    ; 086c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010011, 0x003a2312    ; 086c4: v_cndmask_b32_e64 v17, v18, v17, s14
    dd 0xd5010012, 0x001d0b13    ; 086cc: v_cndmask_b32_e64 v18, v19, 5, s7
    dd 0xbf870112    ; 086d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010010, 0x00322111    ; 086d8: v_cndmask_b32_e64 v16, v17, v16, s12
    dd 0xd5010011, 0x01a90912    ; 086e0: v_cndmask_b32_e64 v17, v18, 4, vcc_lo
    dd 0xbf870112    ; 086e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x002e1f10    ; 086ec: v_cndmask_b32_e64 v15, v16, v15, s11
    dd 0xd5010010, 0x00090711    ; 086f4: v_cndmask_b32_e64 v16, v17, 3, s2
    dd 0xbf870112    ; 086fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000e, 0x001a1d0f    ; 08700: v_cndmask_b32_e64 v14, v15, v14, s6
    dd 0xd501000f, 0x000d0510    ; 08708: v_cndmask_b32_e64 v15, v16, 2, s3
    dd 0xbf870112    ; 08710: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x02006d0e    ; 08714: v_readlane_b32 s19, v14, s54
    dd 0xd501000e, 0x0011030f    ; 0871c: v_cndmask_b32_e64 v14, v15, 1, s4
    dd 0xbf870091    ; 08724: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000e, 0x0015010e    ; 08728: v_cndmask_b32_e64 v14, v14, 0, s5
    dd 0xcf452085, 0x000e0083, 0x0e400e0f    ; 08730: v_dual_lshlrev_b32 v15, 5, v14 :: v_dual_bitop2_b32 v14, 3, v14 bitop3:0x40
    dd 0xbf870091    ; 0873c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1eff, 0x7fffff80    ; 08740: v_and_b32_e32 v15, 0x7fffff80, v15
    dd 0xd658000e, 0x04d61f0e    ; 08748: v_or3_b32 v14, v14, v15, v53
    dd 0xbfa21260    ; 08750: s_cbranch_scc1 4704
    dd 0xd44a000b, 0x02020280    ; 08754: v_cmp_eq_u32_e64 s11, 0, v1
    dd 0xd44a000c, 0x02020281    ; 0875c: v_cmp_eq_u32_e64 s12, 1, v1
    dd 0xd44a000e, 0x02020282    ; 08764: v_cmp_eq_u32_e64 s14, 2, v1
    dd 0xd44a000f, 0x02020283    ; 0876c: v_cmp_eq_u32_e64 s15, 3, v1
    dd 0xd44a0010, 0x02020284    ; 08774: v_cmp_eq_u32_e64 s16, 4, v1
    dd 0xd44a0011, 0x02020285    ; 0877c: v_cmp_eq_u32_e64 s17, 5, v1
    dd 0xd501000d, 0x00561b02    ; 08784: v_cndmask_b32_e64 v13, v2, v13, s21
    dd 0xd7600015, 0x0200290e    ; 0878c: v_readlane_b32 s21, v14, s20
    dd 0xd44c0006, 0x02020286    ; 08794: v_cmp_gt_u32_e64 s6, 6, v1
    dd 0xd501000e, 0x002c3e80    ; 0879c: v_cndmask_b32_e64 v14, 0, s31, s11
    dd 0xd501000f, 0x002c3c80    ; 087a4: v_cndmask_b32_e64 v15, 0, s30, s11
    dd 0xd5010010, 0x002c3680    ; 087ac: v_cndmask_b32_e64 v16, 0, s27, s11
    dd 0xd5010011, 0x002c4480    ; 087b4: v_cndmask_b32_e64 v17, 0, s34, s11
    dd 0xd501000c, 0x004a190d    ; 087bc: v_cndmask_b32_e64 v12, v13, v12, s18
    dd 0xd501000d, 0x0030490e    ; 087c4: v_cndmask_b32_e64 v13, v14, s36, s12
    dd 0xd501000e, 0x0030470f    ; 087cc: v_cndmask_b32_e64 v14, v15, s35, s12
    dd 0xd501000f, 0x00304b10    ; 087d4: v_cndmask_b32_e64 v15, v16, s37, s12
    dd 0xd5010010, 0x00304d11    ; 087dc: v_cndmask_b32_e64 v16, v17, s38, s12
    dd 0xd501000b, 0x0036170c    ; 087e4: v_cndmask_b32_e64 v11, v12, v11, s13
    dd 0xd501000c, 0x0038530d    ; 087ec: v_cndmask_b32_e64 v12, v13, s41, s14
    dd 0xd501000d, 0x00384f0e    ; 087f4: v_cndmask_b32_e64 v13, v14, s39, s14
    dd 0xd501000e, 0x0038510f    ; 087fc: v_cndmask_b32_e64 v14, v15, s40, s14
    dd 0xd501000f, 0x00385910    ; 08804: v_cndmask_b32_e64 v15, v16, s44, s14
    dd 0xd501000a, 0x002a150b    ; 0880c: v_cndmask_b32_e64 v10, v11, v10, s10
    dd 0xd501000b, 0x003c5f0c    ; 08814: v_cndmask_b32_e64 v11, v12, s47, s15
    dd 0xd501000c, 0x003c5b0d    ; 0881c: v_cndmask_b32_e64 v12, v13, s45, s15
    dd 0xd501000d, 0x003c5d0e    ; 08824: v_cndmask_b32_e64 v13, v14, s46, s15
    dd 0xd501000e, 0x003c610f    ; 0882c: v_cndmask_b32_e64 v14, v15, s48, s15
    dd 0xd5010009, 0x0026130a    ; 08834: v_cndmask_b32_e64 v9, v10, v9, s9
    dd 0xd501000a, 0x0040670b    ; 0883c: v_cndmask_b32_e64 v10, v11, s51, s16
    dd 0xd501000c, 0x0040630c    ; 08844: v_cndmask_b32_e64 v12, v12, s49, s16
    dd 0xd501000d, 0x0040650d    ; 0884c: v_cndmask_b32_e64 v13, v13, s50, s16
    dd 0xd501000e, 0x0040690e    ; 08854: v_cndmask_b32_e64 v14, v14, s52, s16
    dd 0xd5010009, 0x00221109    ; 0885c: v_cndmask_b32_e64 v9, v9, v8, s8
    dd 0xd501000b, 0x0044270a    ; 08864: v_cndmask_b32_e64 v11, v10, s19, s17
    dd 0x861b9f1a    ; 0886c: s_ashr_i32 s27, s26, 31
    dd 0xd501000a, 0x00446b0d    ; 08870: v_cndmask_b32_e64 v10, v13, s53, s17
    dd 0xd5010008, 0x00442b0e    ; 08878: v_cndmask_b32_e64 v8, v14, s21, s17
    dd 0xd5010007, 0x001e0f09    ; 08880: v_cndmask_b32_e64 v7, v9, v7, s7
    dd 0xaa88861a    ; 08888: s_mul_u64 s[8:9], s[26:27], 6
    dd 0xbf870091    ; 0888c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020c0d07    ; 08890: v_cndmask_b32_e32 v6, v7, v6, vcc_lo
    dd 0xd5010005, 0x000a0b06    ; 08894: v_cndmask_b32_e64 v5, v6, v5, s2
    dd 0xbf870091    ; 0889c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x000e0905    ; 088a0: v_cndmask_b32_e64 v4, v5, v4, s3
    dd 0xd5010003, 0x00120704    ; 088a8: v_cndmask_b32_e64 v3, v4, v3, s4
    dd 0xbf870091    ; 088b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x00160503    ; 088b4: v_cndmask_b32_e64 v2, v3, v2, s5
    dd 0xd7600002, 0x02002902    ; 088bc: v_readlane_b32 s2, v2, s20
    dd 0xbf870001    ; 088c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010009, 0x0044050c    ; 088c8: v_cndmask_b32_e64 v9, v12, s2, s17
    dd 0xbe832006    ; 088d0: s_and_saveexec_b32 s3, s6
    dd 0xbfa5009f    ; 088d4: s_cbranch_execz 159
    dd 0xd60b0002, 0x04050d33    ; 088d8: v_mad_u32_u24 v2, v51, 6, v1
    dd 0x7e060280    ; 088e0: v_mov_b32_e32 v3, 0
    dd 0xa004801f    ; 088e4: s_add_f32 s4, s31, 0
    dd 0x8b057e2a    ; 088e8: s_and_b32 s5, s42, exec_lo
    dd 0xbf870112    ; 088ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30180482    ; 088f0: v_lshlrev_b32_e32 v12, 2, v2
    dd 0x50080408    ; 088f4: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042404    ; 088f8: s_add_f32 s4, s4, s36
    dd 0xbf881f9f    ; 088fc: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0c    ; 08900: ds_store_b32 v12, v10 offset:29696
    dd 0xa0042904    ; 08908: s_add_f32 s4, s4, s41
    dd 0x3e080882    ; 0890c: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 08910: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042f04    ; 08914: s_add_f32 s4, s4, s47
    dd 0x500c085a    ; 08918: v_add_nc_u64_e32 v[6:7], s[90:91], v[4:5]
    dd 0x5008085c    ; 0891c: v_add_nc_u64_e32 v[4:5], s[92:93], v[4:5]
    dd 0xbf870599    ; 08920: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0043304    ; 08924: s_add_f32 s4, s4, s51
    dd 0xa0041304    ; 08928: s_add_f32 s4, s4, s19
    dd 0xbf87059b    ; 0892c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa004ff04, 0x1e3ce508    ; 08930: s_add_f32 s4, s4, 0x1e3ce508
    dd 0xd6fc7c03, 0x042c0804    ; 08938: v_div_scale_f32 v3, null, s4, s4, v11
    dd 0xd6fc6a0d, 0x042c090b    ; 08940: v_div_scale_f32 v13, vcc_lo, v11, s4, v11
    dd 0xbf8702a2    ; 08948: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e1c5503    ; 0894c: v_rcp_f32_e32 v14, v3
    dd 0x7e000000    ; 08950: v_nop
    dd 0xd613000f, 0x23ca1d03    ; 08954: v_fma_f32 v15, -v3, v14, 1.0
    dd 0xbf870091    ; 0895c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1d0f    ; 08960: v_fmac_f32_e32 v14, v15, v14
    dd 0x101e1d0d    ; 08964: v_mul_f32_e32 v15, v13, v14
    dd 0xbf870091    ; 08968: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x24361f03    ; 0896c: v_fma_f32 v16, -v3, v15, v13
    dd 0x561e1d10    ; 08974: v_fmac_f32_e32 v15, v16, v14
    dd 0xbf870091    ; 08978: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x24361f03    ; 0897c: v_fma_f32 v3, -v3, v15, v13
    dd 0xd6370003, 0x043e1d03    ; 08984: v_div_fmas_f32 v3, v3, v14, v15
    dd 0xbf870091    ; 0898c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x042c0903    ; 08990: v_div_fixup_f32 v3, v3, s4, v11
    dd 0x10060667    ; 08998: v_mul_f32_e32 v3, s103, v3
    dd 0xbfa10059    ; 0899c: s_cbranch_scc0 89
    dd 0xbf880f9f    ; 089a0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 089a4: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 089b0: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 089bc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 089c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380818ff, 0x00011c00    ; 089c4: v_or_b32_e32 v4, 0x11c00, v12
    dd 0x4a0a18ff, 0x00011d80    ; 089cc: v_add_nc_u32_e32 v5, 0x11d80, v12
    dd 0xbf881f9f    ; 089d4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 089d8: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 089e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 089e4: ds_store_b32 v5, v3
    dd 0xbfa0004d    ; 089ec: s_branch 77
    dd 0xbf8701a1    ; 089f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6fc7c04, 0x0408cc66    ; 089f4: v_div_scale_f32 v4, null, s102, s102, v2
    dd 0xd6fc6a06, 0x0408cd02    ; 089fc: v_div_scale_f32 v6, vcc_lo, v2, s102, v2
    dd 0xd6fc7c07, 0x040ccc66    ; 08a04: v_div_scale_f32 v7, null, s102, s102, v3
    dd 0xbf870003    ; 08a0c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e105504    ; 08a10: v_rcp_f32_e32 v8, v4
    dd 0xd6fc0009, 0x040ccd03    ; 08a14: v_div_scale_f32 v9, s0, v3, s102, v3
    dd 0xd6fc7c0b, 0x0414cc66    ; 08a1c: v_div_scale_f32 v11, null, s102, s102, v5
    dd 0xd6fc010c, 0x0414cd05    ; 08a24: v_div_scale_f32 v12, s1, v5, s102, v5
    dd 0x7e1a5507    ; 08a2c: v_rcp_f32_e32 v13, v7
    dd 0xbf870392    ; 08a30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_3)
    dd 0x7e1c550b    ; 08a34: v_rcp_f32_e32 v14, v11
    dd 0xd613000f, 0x23ca1104    ; 08a38: v_fma_f32 v15, -v4, v8, 1.0
    dd 0xbf870116    ; 08a40: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130010, 0x23ca1b07    ; 08a44: v_fma_f32 v16, -v7, v13, 1.0
    dd 0x5610110f    ; 08a4c: v_fmac_f32_e32 v8, v15, v8
    dd 0xbf870115    ; 08a50: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd613000f, 0x23ca1d0b    ; 08a54: v_fma_f32 v15, -v11, v14, 1.0
    dd 0xc8061b10, 0x0d101106    ; 08a5c: v_dual_fmac_f32 v13, v16, v13 :: v_dual_mul_f32 v16, v6, v8
    dd 0xbf870111    ; 08a64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc8061d0f, 0x0e0e1b09    ; 08a68: v_dual_fmac_f32 v14, v15, v14 :: v_dual_mul_f32 v15, v9, v13
    dd 0xd6130011, 0x241a2104    ; 08a70: v_fma_f32 v17, -v4, v16, v6
    dd 0xbf870112    ; 08a78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf0d310c, 0x000e1107, 0x13090f12    ; 08a7c: v_dual_mul_f32 v18, v12, v14 :: v_dual_fma_f32 v19, -v7, v15, v9
    dd 0x56201111    ; 08a88: v_fmac_f32_e32 v16, v17, v8
    dd 0xbf870112    ; 08a8c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130011, 0x2432250b    ; 08a90: v_fma_f32 v17, -v11, v18, v12
    dd 0xcf013113, 0x000d1104, 0x0406100f    ; 08a98: v_dual_fmac_f32 v15, v19, v13 :: v_dual_fma_f32 v4, -v4, v16, v6
    dd 0xbf870111    ; 08aa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf013111, 0x000e1107, 0x06090f12    ; 08aa8: v_dual_fmac_f32 v18, v17, v14 :: v_dual_fma_f32 v6, -v7, v15, v9
    dd 0xd6370004, 0x04421104    ; 08ab4: v_div_fmas_f32 v4, v4, v8, v16
    dd 0xbeea0000    ; 08abc: s_mov_b32 vcc_lo, s0
    dd 0xbf870192    ; 08ac0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6130007, 0x2432250b    ; 08ac4: v_fma_f32 v7, -v11, v18, v12
    dd 0xd6370006, 0x043e1b06    ; 08acc: v_div_fmas_f32 v6, v6, v13, v15
    dd 0xbf8701a3    ; 08ad4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6270002, 0x0408cd04    ; 08ad8: v_div_fixup_f32 v2, v4, s102, v2
    dd 0xbeea0001    ; 08ae0: s_mov_b32 vcc_lo, s1
    dd 0xd6370004, 0x044a1d07    ; 08ae4: v_div_fmas_f32 v4, v7, v14, v18
    dd 0xbf870113    ; 08aec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6270003, 0x040ccd06    ; 08af0: v_div_fixup_f32 v3, v6, s102, v3
    dd 0xd6270005, 0x0414cd04    ; 08af8: v_div_fixup_f32 v5, v4, s102, v5
    dd 0xbfa0e215    ; 08b00: s_branch 57877
    dd 0xbf880f9f    ; 08b04: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 08b08: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08b14: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 08b18: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08b24: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08b28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 08b2c: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 08b30: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 08b38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606068c    ; 08b3c: v_and_b32_e32 v3, 12, v3
    dd 0xd6350003, 0x040d190a    ; 08b40: v_mad_u32 v3, v10, 12, v3
    dd 0xbf880f9f    ; 08b48: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 08b4c: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e037e    ; 08b54: s_or_b32 exec_lo, exec_lo, s3
    dd 0x8b040106    ; 08b58: s_and_b32 s4, s6, s1
    dd 0xbe810018    ; 08b5c: s_mov_b32 s1, s24
    dd 0xbe832004    ; 08b60: s_and_saveexec_b32 s3, s4
    dd 0xbfa50052    ; 08b64: s_cbranch_execz 82
    dd 0xbf88ff83    ; 08b68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050d34    ; 08b6c: v_mad_u32_u24 v2, v52, 6, v1
    dd 0x7e060280    ; 08b74: v_mov_b32_e32 v3, 0
    dd 0xa004801e    ; 08b78: s_add_f32 s4, s30, 0
    dd 0x8b012a7e    ; 08b7c: s_and_b32 s1, exec_lo, s42
    dd 0xbf870112    ; 08b80: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 08b84: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080408    ; 08b88: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042304    ; 08b8c: s_add_f32 s4, s4, s35
    dd 0xbf881f9f    ; 08b90: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 08b94: ds_store_b32 v10, v8 offset:29696
    dd 0xa0042704    ; 08b9c: s_add_f32 s4, s4, s39
    dd 0x3e080882    ; 08ba0: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 08ba4: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042d04    ; 08ba8: s_add_f32 s4, s4, s45
    dd 0x500c085a    ; 08bac: v_add_nc_u64_e32 v[6:7], s[90:91], v[4:5]
    dd 0x5008085c    ; 08bb0: v_add_nc_u64_e32 v[4:5], s[92:93], v[4:5]
    dd 0xbf870599    ; 08bb4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0043104    ; 08bb8: s_add_f32 s4, s4, s49
    dd 0xa0020204    ; 08bbc: s_add_f32 s2, s4, s2
    dd 0xbf87059b    ; 08bc0: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa002ff02, 0x1e3ce508    ; 08bc4: s_add_f32 s2, s2, 0x1e3ce508
    dd 0xd6fc7c03, 0x04240402    ; 08bcc: v_div_scale_f32 v3, null, s2, s2, v9
    dd 0xd6fc6a0b, 0x04240509    ; 08bd4: v_div_scale_f32 v11, vcc_lo, v9, s2, v9
    dd 0xbf8702a2    ; 08bdc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e185503    ; 08be0: v_rcp_f32_e32 v12, v3
    dd 0x7e000000    ; 08be4: v_nop
    dd 0xd613000d, 0x23ca1903    ; 08be8: v_fma_f32 v13, -v3, v12, 1.0
    dd 0xbf870091    ; 08bf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5618190d    ; 08bf4: v_fmac_f32_e32 v12, v13, v12
    dd 0x101a190b    ; 08bf8: v_mul_f32_e32 v13, v11, v12
    dd 0xbf870091    ; 08bfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x242e1b03    ; 08c00: v_fma_f32 v14, -v3, v13, v11
    dd 0x561a190e    ; 08c08: v_fmac_f32_e32 v13, v14, v12
    dd 0xbf870091    ; 08c0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x242e1b03    ; 08c10: v_fma_f32 v3, -v3, v13, v11
    dd 0xd6370003, 0x04361903    ; 08c18: v_div_fmas_f32 v3, v3, v12, v13
    dd 0xbf870091    ; 08c20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x04240503    ; 08c24: v_div_fixup_f32 v3, v3, s2, v9
    dd 0x10060667    ; 08c2c: v_mul_f32_e32 v3, s103, v3
    dd 0xbeea0001    ; 08c30: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 08c34: s_cbranch_vccz 21
    dd 0xbf880f9f    ; 08c38: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 08c3c: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 08c48: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 08c54: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 08c58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 08c5c: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 08c64: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0x8c017e18    ; 08c6c: s_or_b32 s1, s24, exec_lo
    dd 0xbf881f9f    ; 08c70: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 08c74: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 08c7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 08c80: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 08c88: s_branch 9
    dd 0xbf880f9f    ; 08c8c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 08c90: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08c9c: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 08ca0: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0x8c017e18    ; 08cac: s_or_b32 s1, s24, exec_lo
    dd 0xbfc50000    ; 08cb0: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08cb4: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf8704a9    ; 08cb8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x91027e18    ; 08cbc: s_and_not1_b32 s2, s24, exec_lo
    dd 0x8b017e01    ; 08cc0: s_and_b32 s1, s1, exec_lo
    dd 0x8c180102    ; 08cc4: s_or_b32 s24, s2, s1
    dd 0x8c7e197e    ; 08cc8: s_or_b32 exec_lo, exec_lo, s25
    dd 0xbe812018    ; 08ccc: s_and_saveexec_b32 s1, s24
    dd 0xbfa5000c    ; 08cd0: s_cbranch_execz 12
    dd 0xbf88ff83    ; 08cd4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 08cd8: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 08cdc: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 08ce4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360606ff, 0x1ffffffc    ; 08ce8: v_and_b32_e32 v3, 0x1ffffffc, v3
    dd 0xd6350003, 0x040d1908    ; 08cf0: v_mad_u32 v3, v8, 12, v3
    dd 0xbf880f9f    ; 08cf8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 08cfc: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e017e    ; 08d04: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 08d08: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 08d0c: s_barrier_signal -1
    dd 0x85028261    ; 08d10: s_lshr_b32 s2, s97, 2
    dd 0x96046061    ; 08d14: s_mul_i32 s4, s97, s96
    dd 0xbf94ffff    ; 08d18: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 08d1c: s_mov_b32 s1, exec_lo
    dd 0x7d980002    ; 08d20: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa50048    ; 08d24: s_cbranch_execz 72
    dd 0xbf88ff83    ; 08d28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x161400b0    ; 08d2c: v_mul_u32_u24_e32 v10, 48, v0
    dd 0xbe850080    ; 08d30: s_mov_b32 s5, 0
    dd 0xbe880038    ; 08d34: s_mov_b32 s8, s56
    dd 0x86099f38    ; 08d38: s_ashr_i32 s9, s56, 31
    dd 0x84868204    ; 08d3c: s_lshl_b64 s[6:7], s[4:5], 2
    dd 0xbe830005    ; 08d40: s_mov_b32 s3, s5
    dd 0xa9860656    ; 08d44: s_add_nc_u64 s[6:7], s[86:87], s[6:7]
    dd 0xbf880f9f    ; 08d48: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x0200000a    ; 08d4c: ds_load_b128 v[2:5], v10 offset:25088
    dd 0xdbfc6210, 0x0600000a    ; 08d54: ds_load_b128 v[6:9], v10 offset:25104
    dd 0xbf88ff83    ; 08d5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc6220, 0x0a00000a    ; 08d60: ds_load_b128 v[10:13], v10 offset:25120
    dd 0xaa820208    ; 08d68: s_mul_u64 s[2:3], s[8:9], s[2:3]
    dd 0xbf870499    ; 08d6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 08d70: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa9820206    ; 08d74: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbfc60002    ; 08d78: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010105    ; 08d7c: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbfc60001    ; 08d84: s_wait_dscnt 0x1
    dd 0xd71e0008, 0x02010108    ; 08d88: v_bcnt_u32_b32 v8, v8, 0
    dd 0xbfc60000    ; 08d90: s_wait_dscnt 0x0
    dd 0xd71e000b, 0x0201010b    ; 08d94: v_bcnt_u32_b32 v11, v11, 0
    dd 0xd71e0002, 0x02010102    ; 08d9c: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e000c, 0x0201010c    ; 08da4: v_bcnt_u32_b32 v12, v12, 0
    dd 0xd71e0009, 0x02010109    ; 08dac: v_bcnt_u32_b32 v9, v9, 0
    dd 0xd71e0006, 0x02010106    ; 08db4: v_bcnt_u32_b32 v6, v6, 0
    dd 0xd71e0003, 0x02010103    ; 08dbc: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e000d, 0x0201010d    ; 08dc4: v_bcnt_u32_b32 v13, v13, 0
    dd 0xbf88ff83    ; 08dcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71e000a, 0x0201010a    ; 08dd0: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e0007, 0x02010107    ; 08dd8: v_bcnt_u32_b32 v7, v7, 0
    dd 0xd71e0004, 0x02010104    ; 08de0: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd655000b, 0x0436170c    ; 08de8: v_add3_u32 v11, v12, v11, v13
    dd 0xbf870214    ; 08df0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x042a1109    ; 08df4: v_add3_u32 v8, v9, v8, v10
    dd 0xd6550005, 0x041e0b06    ; 08dfc: v_add3_u32 v5, v6, v5, v7
    dd 0xbf870214    ; 08e04: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550003, 0x04120503    ; 08e08: v_add3_u32 v3, v3, v2, v4
    dd 0xd7380002, 0x02021688    ; 08e10: v_lshlrev_b16 v2.l, 8, v11.l
    dd 0xbf870113    ; 08e18: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7384002, 0x02020a88    ; 08e1c: v_lshlrev_b16 v2.h, 8, v5.l op_sel:[0,0,1]
    dd 0xd7634003, 0x02020508    ; 08e24: v_or_b16 v3.h, v8.l, v2.l op_sel:[0,0,1]
    dd 0xbf870002    ; 08e2c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7631003, 0x02020503    ; 08e30: v_or_b16 v3.l, v3.l, v2.h op_sel:[0,1,0]
    dd 0xbf880f9f    ; 08e38: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01890000, 0x00000000    ; 08e3c: global_store_b32 v0, v3, s[2:3] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 08e48: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 08e4c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x96026239    ; 08e50: s_mul_i32 s2, s57, s98
    dd 0xbf870009    ; 08e54: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x02020002    ; 08e58: v_cmp_le_i32_e64 s1, s2, v0
    dd 0x7c880002    ; 08e60: v_cmp_gt_i32_e32 vcc_lo, s2, v0
    dd 0xbe82206a    ; 08e64: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa50078    ; 08e68: s_cbranch_execz 120
    dd 0xbf88ff83    ; 08e6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448082, 0x00000080, 0x04000002    ; 08e70: v_dual_lshlrev_b32 v2, 2, v0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 08e7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d87400, 0x03000002    ; 08e80: ds_load_b32 v3, v2 offset:29696
    dd 0xbe83007e    ; 08e88: s_mov_b32 s3, exec_lo
    dd 0x7d9a6680    ; 08e8c: v_cmpx_ne_u32_e32 0, v51
    dd 0xbfa50044    ; 08e90: s_cbranch_execz 68
    dd 0xca100080, 0x04040080    ; 08e94: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xbe8600c1    ; 08e9c: s_mov_b32 s6, -1
    dd 0xbe85007e    ; 08ea0: s_mov_b32 s5, exec_lo
    dd 0x7d9a6681    ; 08ea4: v_cmpx_ne_u32_e32 1, v51
    dd 0xbfa50022    ; 08ea8: s_cbranch_execz 34
    dd 0xbfc60000    ; 08eac: s_wait_dscnt 0x0
    dd 0xd72c0006, 0x02011903    ; 08eb0: v_mul_lo_u32 v6, v3, 12
    dd 0xcf212080, 0x00000086, 0x05403304    ; 08eb8: v_dual_mov_b32 v4, 0 :: v_dual_bitop2_b32 v5, 6, v51 bitop3:0x40
    dd 0x7e0e0280    ; 08ec4: v_mov_b32_e32 v7, 0
    dd 0xbe860080    ; 08ec8: s_mov_b32 s6, 0
    dd 0xbf870002    ; 08ecc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e100305    ; 08ed0: v_mov_b32_e32 v8, v5
    dd 0xbf88ff83    ; 08ed4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870114    ; 08ed8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a120cff, 0x00006200    ; 08edc: v_add_nc_u32_e32 v9, 0x6200, v6
    dd 0xcf410088, 0x000600c2, 0x08000806    ; 08ee4: v_dual_add_nc_u32 v6, 8, v6 :: v_dual_add_nc_u32 v8, -2, v8
    dd 0xbf881f9f    ; 08ef0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x0a000009    ; 08ef4: ds_load_2addr_b32 v[10:11], v9 offset1:1
    dd 0x7c941080    ; 08efc: v_cmp_eq_u32_e32 vcc_lo, 0, v8
    dd 0x8c06066a    ; 08f00: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 08f04: s_wait_dscnt 0x0
    dd 0xd71e0007, 0x02020f0b    ; 08f08: v_bcnt_u32_b32 v7, v11, v7
    dd 0xd71e0004, 0x0202090a    ; 08f10: v_bcnt_u32_b32 v4, v10, v4
    dd 0x917e067e    ; 08f18: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffed    ; 08f1c: s_cbranch_execnz 65517
    dd 0x8c7e067e    ; 08f20: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870001    ; 08f24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080f04    ; 08f28: v_add_nc_u32_e32 v4, v4, v7
    dd 0x7c9a0b33    ; 08f2c: v_cmp_ne_u32_e32 vcc_lo, v51, v5
    dd 0x92067e6a    ; 08f30: s_or_not1_b32 s6, vcc_lo, exec_lo
    dd 0x8c7e057e    ; 08f34: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe852006    ; 08f38: s_and_saveexec_b32 s5, s6
    dd 0xbfa50017    ; 08f3c: s_cbranch_execz 23
    dd 0xcf454082, 0x00050133, 0x05000506    ; 08f40: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_sub_nc_u32 v5, v51, v5
    dd 0xbe860080    ; 08f4c: s_mov_b32 s6, 0
    dd 0xbfc60000    ; 08f50: s_wait_dscnt 0x0
    dd 0xbf870001    ; 08f54: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350006, 0x04191903    ; 08f58: v_mad_u32 v6, v3, 12, v6
    dd 0xbf870002    ; 08f60: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0a0ac1    ; 08f64: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf881f9f    ; 08f68: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86200, 0x07000006    ; 08f6c: ds_load_b32 v7, v6 offset:25088
    dd 0xbf88ff83    ; 08f74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0c84    ; 08f78: v_add_nc_u32_e32 v6, 4, v6
    dd 0x7c940a80    ; 08f7c: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c06066a    ; 08f80: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 08f84: s_wait_dscnt 0x0
    dd 0xd71e0004, 0x02020907    ; 08f88: v_bcnt_u32_b32 v4, v7, v4
    dd 0x917e067e    ; 08f90: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6fff2    ; 08f94: s_cbranch_execnz 65522
    dd 0x8c7e067e    ; 08f98: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 08f9c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e057e    ; 08fa0: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf8700c9    ; 08fa4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c7e037e    ; 08fa8: s_or_b32 exec_lo, exec_lo, s3
    dd 0x300a6682    ; 08fac: v_lshlrev_b32_e32 v5, 2, v51
    dd 0x8b6a2a7e    ; 08fb0: s_and_b32 vcc_lo, exec_lo, s42
    dd 0xbfc60000    ; 08fb4: s_wait_dscnt 0x0
    dd 0xd6350003, 0x04151903    ; 08fb8: v_mad_u32 v3, v3, 12, v5
    dd 0xbf880f9f    ; 08fc0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x03000003    ; 08fc4: ds_load_b32 v3, v3 offset:25088
    dd 0xbfc60000    ; 08fcc: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050103    ; 08fd0: v_bfe_u32 v1, v3, 0, v1
    dd 0xbf870001    ; 08fd8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0001, 0x02020901    ; 08fdc: v_bcnt_u32_b32 v1, v1, v4
    dd 0xbfa30007    ; 08fe4: s_cbranch_vccz 7
    dd 0xbf88ff87    ; 08fe8: s_wait_alu depctr_vm_vsrc(1)
    dd 0x4a0404ff, 0x00011f00    ; 08fec: v_add_nc_u32_e32 v2, 0x11f00, v2
    dd 0xbf880f9f    ; 08ff4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 08ff8: ds_store_b32 v2, v1
    dd 0xbfa00012    ; 09000: s_branch 18
    dd 0xbe850080    ; 09004: s_mov_b32 s5, 0
    dd 0x96066121    ; 09008: s_mul_i32 s6, s33, s97
    dd 0x861b9f1a    ; 0900c: s_ashr_i32 s27, s26, 31
    dd 0x84888204    ; 09010: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0xbe8a0062    ; 09014: s_mov_b32 s10, s98
    dd 0xa9880856    ; 09018: s_add_nc_u64 s[8:9], s[86:87], s[8:9]
    dd 0xbe870005    ; 0901c: s_mov_b32 s7, s5
    dd 0xbe8b0005    ; 09020: s_mov_b32 s11, s5
    dd 0x84868206    ; 09024: s_lshl_b64 s[6:7], s[6:7], 2
    dd 0xaa8a0a1a    ; 09028: s_mul_u64 s[10:11], s[26:27], s[10:11]
    dd 0xa9860608    ; 0902c: s_add_nc_u64 s[6:7], s[8:9], s[6:7]
    dd 0x8488820a    ; 09030: s_lshl_b64 s[8:9], s[10:11], 2
    dd 0xbf870009    ; 09034: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860806    ; 09038: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xbf880f9f    ; 0903c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068006, 0x00890000, 0x00000000    ; 09040: global_store_b32 v0, v1, s[6:7] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 0904c: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 09050: s_or_b32 exec_lo, exec_lo, s2
    dd 0x81028f1c    ; 09054: s_add_co_i32 s2, s28, 15
    dd 0xbfc10000    ; 09058: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 0905c: s_barrier_signal -1
    dd 0x86039f02    ; 09060: s_ashr_i32 s3, s2, 31
    dd 0xbf870499    ; 09064: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85039c03    ; 09068: s_lshr_b32 s3, s3, 28
    dd 0x81020302    ; 0906c: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 09070: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x86028402    ; 09074: s_ashr_i32 s2, s2, 4
    dd 0x8b037e2a    ; 09078: s_and_b32 s3, s42, exec_lo
    dd 0xbf94ffff    ; 0907c: s_barrier_wait 0xffff
    dd 0xbfa10788    ; 09080: s_cbranch_scc0 1928
    dd 0xbf02901c    ; 09084: s_cmp_gt_i32 s28, 16
    dd 0x980380c1    ; 09088: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 0908c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b050300    ; 09090: s_and_b32 s5, s0, s3
    dd 0xbe832005    ; 09094: s_and_saveexec_b32 s3, s5
    dd 0xbfa5001f    ; 09098: s_cbranch_execz 31
    dd 0xbf88ff83    ; 0909c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 090a0: v_mov_b32_e32 v1, 0
    dd 0x8705c102    ; 090a4: s_lshl1_add_u32 s5, s2, -1
    dd 0x8106c102    ; 090a8: s_add_co_i32 s6, s2, -1
    dd 0x7e040205    ; 090ac: v_mov_b32_e32 v2, s5
    dd 0xbf880f9f    ; 090b0: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc058, 0x01180002, 0x00000001    ; 090b4: global_atomic_inc_u32 v2, v1, v2, s[88:89] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 090c0: s_wait_loadcnt 0x0
    dd 0x7c9a0406    ; 090c4: v_cmp_ne_u32_e32 vcc_lo, s6, v2
    dd 0xbfc50000    ; 090c8: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 090cc: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50011    ; 090d0: s_cbranch_execz 17
    dd 0xbf88ff83    ; 090d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee050058, 0x00080001, 0x00000001    ; 090d8: global_load_b32 v1, v1, s[88:89] scope:SCOPE_DEV
    dd 0xbfc00000    ; 090e4: s_wait_loadcnt 0x0
    dd 0x7c960202    ; 090e8: v_cmp_le_u32_e32 vcc_lo, s2, v1
    dd 0xbfa4000a    ; 090ec: s_cbranch_vccnz 10
    dd 0xbf88ff83    ; 090f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 090f4: v_mov_b32_e32 v1, 0
    dd 0xbf830000    ; 090f8: s_sleep 0
    dd 0xbf880f9f    ; 090fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee050058, 0x00080002, 0x00000001    ; 09100: global_load_b32 v2, v1, s[88:89] scope:SCOPE_DEV
    dd 0xbfc00000    ; 0910c: s_wait_loadcnt 0x0
    dd 0x7c980402    ; 09110: v_cmp_gt_u32_e32 vcc_lo, s2, v2
    dd 0xbfa4fff8    ; 09114: s_cbranch_vccnz 65528
    dd 0x8c7e037e    ; 09118: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc60000    ; 0911c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09120: s_barrier_signal -1
    dd 0xbf94ffff    ; 09124: s_barrier_wait 0xffff
    dd 0xbfc10000    ; 09128: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 0912c: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 09138: s_wait_loadcnt 0x0
    dd 0xbf02901c    ; 0913c: s_cmp_gt_i32 s28, 16
    dd 0x980380c1    ; 09140: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 09144: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b03032a    ; 09148: s_and_b32 s3, s42, s3
    dd 0x8b050300    ; 0914c: s_and_b32 s5, s0, s3
    dd 0xbf870009    ; 09150: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe832005    ; 09154: s_and_saveexec_b32 s3, s5
    dd 0xbfa50009    ; 09158: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0915c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 09160: v_mov_b32_e32 v1, 0
    dd 0x8702c102    ; 09164: s_lshl1_add_u32 s2, s2, -1
    dd 0xbf870009    ; 09168: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e040202    ; 0916c: v_mov_b32_e32 v2, s2
    dd 0xbf880f9f    ; 09170: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc058, 0x01080000, 0x00000001    ; 09174: global_atomic_inc_u32 v1, v2, s[88:89] scope:SCOPE_DEV
    dd 0xbfc50000    ; 09180: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 09184: s_or_b32 exec_lo, exec_lo, s3
    dd 0x850c8461    ; 09188: s_lshr_b32 s12, s97, 4
    dd 0x81028721    ; 0918c: s_add_co_i32 s2, s33, 7
    dd 0xbe850080    ; 09190: s_mov_b32 s5, 0
    dd 0x960d210c    ; 09194: s_mul_i32 s13, s12, s33
    dd 0x8b0eff02, 0x000001f8    ; 09198: s_and_b32 s14, s2, 0x1f8
    dd 0x84888204    ; 091a0: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0x960e0c0e    ; 091a4: s_mul_i32 s14, s14, s12
    dd 0xa98a0856    ; 091a8: s_add_nc_u64 s[10:11], s[86:87], s[8:9]
    dd 0xbf08ff0e, 0x00000100    ; 091ac: s_cmp_gt_u32 s14, 0x100
    dd 0xbfa10222    ; 091b4: s_cbranch_scc0 546
    dd 0xbf08ff0e, 0x00000200    ; 091b8: s_cmp_gt_u32 s14, 0x200
    dd 0xbfa10221    ; 091c0: s_cbranch_scc0 545
    dd 0xbe8200c1    ; 091c4: s_mov_b32 s2, -1
    dd 0xbf08ff0e, 0x00000300    ; 091c8: s_cmp_gt_u32 s14, 0x300
    dd 0xbfa1009d    ; 091d0: s_cbranch_scc0 157
    dd 0xbe8f007e    ; 091d4: s_mov_b32 s15, exec_lo
    dd 0x7d98000e    ; 091d8: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50098    ; 091dc: s_cbranch_execz 152
    dd 0xbe82650c    ; 091e0: s_cvt_f32_u32 s2, s12
    dd 0x81900c80    ; 091e4: s_sub_co_i32 s16, 0, s12
    dd 0x8403850c    ; 091e8: s_lshl_b32 s3, s12, 5
    dd 0xbf8702d9    ; 091ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 091f0: v_s_rcp_f32 s2, s2
    dd 0x819103ff, 0x00000300    ; 091f8: s_sub_co_i32 s17, 0x300, s3
    dd 0xbf88ff83    ; 09200: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451082, 0x00000085, 0x06000001    ; 09204: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_lshlrev_b32 v6, 5, v0
    dd 0xcf208080, 0x00000100, 0x07000003    ; 09210: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v7, v0
    dd 0xa202ff02, 0x4f7ffffe    ; 0921c: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 09224: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 09228: s_cvt_u32_f32 s2, s2
    dd 0x96030210    ; 0922c: s_mul_i32 s3, s16, s2
    dd 0xbf870499    ; 09230: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830302    ; 09234: s_mul_hi_u32 s3, s2, s3
    dd 0x81040302    ; 09238: s_add_co_i32 s4, s2, s3
    dd 0xbf870009    ; 0923c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6fa0004, 0x02000900    ; 09240: v_mad_nc_u64_u32 v[4:5], v0, s4, 0
    dd 0x84868804    ; 09248: s_lshl_b64 s[6:7], s[4:5], 8
    dd 0xbf88ff83    ; 0924c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8701c1    ; 09250: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd635000c, 0x041e0a10    ; 09254: v_mad_u32 v12, s16, v5, v7
    dd 0x7e046f05    ; 0925c: v_not_b32_e32 v2, v5
    dd 0x7c980e0d    ; 09260: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0x4a140a81    ; 09264: v_add_nc_u32_e32 v10, 1, v5
    dd 0xd635000d, 0x041e040c    ; 09268: v_mad_u32 v13, s12, v2, v7
    dd 0xca600280, 0x02060eff, 0x00000100    ; 09270: v_dual_cndmask_b32 v2, 0, v1 :: v_dual_add_nc_u32 v7, 0x100, v7
    dd 0x4a0202ff, 0x00000400    ; 0927c: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0xd44b0002, 0x0202180c    ; 09284: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xbf870213    ; 0928c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6520008, 0x00290502    ; 09290: v_lshl_add_u64 v[8:9], v[2:3], 2, s[10:11]
    dd 0xd44b0003, 0x02020e0e    ; 09298: v_cmp_le_u32_e64 s3, s14, v7
    dd 0xbf870003    ; 092a0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x000a1505    ; 092a4: v_cndmask_b32_e64 v2, v5, v10, s2
    dd 0x50080806    ; 092ac: v_add_nc_u64_e32 v[4:5], s[6:7], v[4:5]
    dd 0xbf880f9f    ; 092b0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000008, 0x00000008    ; 092b4: global_load_b128 v[8:11], v[8:9], off
    dd 0xd501000c, 0x000a1b0c    ; 092c0: v_cndmask_b32_e64 v12, v12, v13, s2
    dd 0x8c050503    ; 092c8: s_or_b32 s5, s3, s5
    dd 0x4a1a0481    ; 092cc: v_add_nc_u32_e32 v13, 1, v2
    dd 0xbf870092    ; 092d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202180c    ; 092d4: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xd5010002, 0x000a1b02    ; 092dc: v_cndmask_b32_e64 v2, v2, v13, s2
    dd 0xbf870001    ; 092e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350002, 0x041a0411    ; 092e8: v_mad_u32 v2, s17, v2, v6
    dd 0xbe8200ff, 0x00002000    ; 092f0: s_mov_b32 s2, 0x2000
    dd 0xbfc00000    ; 092f8: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 092fc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09300: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf409002, 0x00060080, 0x086a0806    ; 09304: v_dual_add_nc_u32 v6, s2, v6 :: v_dual_cndmask_b32 v8, 0, v8, vcc_lo
    dd 0xca521280, 0x090a1480    ; 09310: v_dual_cndmask_b32 v9, 0, v9 :: v_dual_cndmask_b32 v10, 0, v10
    dd 0xbf870002    ; 09318: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca6a1680, 0x0b0c1088    ; 0931c: v_dual_cndmask_b32 v11, 0, v11 :: v_dual_lshrrev_b32 v12, 8, v8
    dd 0xcf455088, 0x00080090, 0x0f00080d    ; 09324: v_dual_lshlrev_b32 v13, 8, v8 :: v_dual_lshrrev_b32 v15, 16, v8
    dd 0xbe8200ff, 0x000000ff    ; 09330: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09338: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00090002, 0x0840080e    ; 0933c: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf455088, 0x00090090, 0x11000910    ; 09348: v_dual_lshlrev_b32 v16, 8, v9 :: v_dual_lshrrev_b32 v17, 16, v9
    dd 0xbe8200ff, 0x000000ff    ; 09354: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 0935c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0002, 0x09400912    ; 09360: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf455088, 0x000a0090, 0x14000a13    ; 0936c: v_dual_lshlrev_b32 v19, 8, v10 :: v_dual_lshrrev_b32 v20, 16, v10
    dd 0xbe8200ff, 0x000000ff    ; 09378: s_mov_b32 s2, 0xff
    dd 0xcf552088, 0x000b0002, 0x15400a16    ; 09380: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf455088, 0x000b0090, 0x18000b17    ; 0938c: v_dual_lshlrev_b32 v23, 8, v11 :: v_dual_lshrrev_b32 v24, 16, v11
    dd 0x361616ff, 0x000000ff    ; 09398: v_and_b32_e32 v11, 0xff, v11
    dd 0x363218ff, 0x00ff0000    ; 093a0: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 093a8: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 093b4: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 093bc: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 093c8: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 093d0: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 093dc: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 093e4: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 093f0: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 093fc: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 09408: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 09414: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 09420: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000802    ; 09424: ds_store_b128 v2, v[8:11] offset:29696
    dd 0xbf880f9f    ; 0942c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c02    ; 09430: ds_store_b128 v2, v[12:15] offset:29712
    dd 0x917e057e    ; 09438: s_and_not1_b32 exec_lo, exec_lo, s5
    dd 0xbfa6ff83    ; 0943c: s_cbranch_execnz 65411
    dd 0x8c7e0f7e    ; 09440: s_or_b32 exec_lo, exec_lo, s15
    dd 0xbe820080    ; 09444: s_mov_b32 s2, 0
    dd 0xbe860080    ; 09448: s_mov_b32 s6, 0
    dd 0x8b027e02    ; 0944c: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1017f    ; 09450: s_cbranch_scc0 383
    dd 0xbf88ff83    ; 09454: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00000100    ; 09458: v_or_b32_e32 v1, 0x100, v0
    dd 0x380e00ff, 0x00000200    ; 09460: v_or_b32_e32 v7, 0x200, v0
    dd 0xd44c0002, 0x0202000d    ; 09468: v_cmp_gt_u32_e64 s2, s13, v0
    dd 0x30040082    ; 09470: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xbe850080    ; 09474: s_mov_b32 s5, 0
    dd 0xd44c0003, 0x0202020e    ; 09478: v_cmp_gt_u32_e64 s3, s14, v1
    dd 0x7c980e0d    ; 09480: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0xbf8700b3    ; 09484: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf449082, 0x00070080, 0x02020203    ; 09488: v_dual_lshlrev_b32 v3, 2, v7 :: v_dual_cndmask_b32 v2, 0, v2, s2
    dd 0xbe84650c    ; 09494: s_cvt_f32_u32 s4, s12
    dd 0x81870c80    ; 09498: s_sub_co_i32 s7, 0, s12
    dd 0x02060680    ; 0949c: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870099    ; 094a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6840004, 0x02010004    ; 094a4: v_s_rcp_f32 s4, s4
    dd 0xcf451082, 0x00020082, 0x03000302    ; 094ac: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v3, 2, v3
    dd 0xbf880f9f    ; 094b8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000002    ; 094bc: global_load_b128 v[8:11], v2, s[10:11]
    dd 0xa204ff04, 0x4f7ffffe    ; 094c8: s_mul_f32 s4, s4, 0x4f7ffffe
    dd 0xbf88ff83    ; 094d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05c00a, 0x00000002, 0x00000003    ; 094d4: global_load_b128 v[2:5], v3, s[10:11]
    dd 0xbe846704    ; 094e0: s_cvt_u32_f32 s4, s4
    dd 0xbf87049b    ; 094e4: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96070407    ; 094e8: s_mul_i32 s7, s7, s4
    dd 0x96870704    ; 094ec: s_mul_hi_u32 s7, s4, s7
    dd 0xbf870499    ; 094f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81070704    ; 094f4: s_add_co_i32 s7, s4, s7
    dd 0xd72d0006, 0x02000f00    ; 094f8: v_mul_hi_u32 v6, v0, s7
    dd 0xbf870091    ; 09500: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 09504: v_mul_lo_u32 v12, v6, s12
    dd 0xcf414081, 0x00060100, 0x0c000c0d    ; 0950c: v_dual_add_nc_u32 v13, 1, v6 :: v_dual_sub_nc_u32 v12, v0, v12
    dd 0xbf8700a1    ; 09518: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0004, 0x0202180c    ; 0951c: v_cmp_le_u32_e64 s4, s12, v12
    dd 0x4e1c180c    ; 09524: v_subrev_nc_u32_e32 v14, s12, v12
    dd 0xcf249106, 0x040d010c, 0x0c040e06    ; 09528: v_dual_cndmask_b32 v6, v6, v13, s4 :: v_dual_cndmask_b32 v12, v12, v14, s4
    dd 0xbf870111    ; 09534: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a1a0c81    ; 09538: v_add_nc_u32_e32 v13, 1, v6
    dd 0xd44b0004, 0x0202180c    ; 0953c: v_cmp_le_u32_e64 s4, s12, v12
    dd 0xbf870091    ; 09544: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x00121b06    ; 09548: v_cndmask_b32_e64 v6, v6, v13, s4
    dd 0xd72c000c, 0x02001906    ; 09550: v_mul_lo_u32 v12, v6, s12
    dd 0xbf870091    ; 09558: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c181900    ; 0955c: v_sub_nc_u32_e32 v12, v0, v12
    dd 0x30181885    ; 09560: v_lshlrev_b32_e32 v12, 5, v12
    dd 0xbf870141    ; 09564: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0006, 0x0431ff06, 0x00000300    ; 09568: v_mad_u32_u24 v6, v6, 0x300, v12
    dd 0xbfc00001    ; 09574: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x02080080, 0x09020908    ; 09578: v_dual_cndmask_b32 v8, 0, v8, s2 :: v_dual_cndmask_b32 v9, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0b020b0a    ; 09584: v_dual_cndmask_b32 v10, 0, v10, s2 :: v_dual_cndmask_b32 v11, 0, v11, s2
    dd 0xcf551088, 0x00080088, 0x0d00080c    ; 09590: v_dual_lshrrev_b32 v12, 8, v8 :: v_dual_lshlrev_b32 v13, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 0959c: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 095a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x0840080f    ; 095a8: v_dual_lshrrev_b32 v15, 16, v8 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x1000090e    ; 095b4: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_lshlrev_b32 v16, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 095c0: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400911    ; 095c8: v_dual_lshrrev_b32 v17, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x13000a12    ; 095d4: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_lshlrev_b32 v19, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 095e0: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 095e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x15400a14    ; 095ec: v_dual_lshrrev_b32 v20, 16, v10 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf551088, 0x000b0088, 0x17000b16    ; 095f8: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_lshlrev_b32 v23, 8, v11
    dd 0xbe8200ff, 0x000000ff    ; 09604: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x000b0002, 0x0b400b18    ; 0960c: v_dual_lshrrev_b32 v24, 16, v11 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0x363218ff, 0x00ff0000    ; 09618: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 09620: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 0962c: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 09634: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 09640: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 09648: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 09654: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 0965c: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 09668: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 09674: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 09680: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 0968c: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 09698: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000806    ; 0969c: ds_store_b128 v6, v[8:11] offset:29696
    dd 0xbf880f9f    ; 096a4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c06    ; 096a8: ds_store_b128 v6, v[12:15] offset:29712
    dd 0xbfc50000    ; 096b0: s_wait_xcnt 0x0
    dd 0xbe842003    ; 096b4: s_and_saveexec_b32 s4, s3
    dd 0xbfa5007c    ; 096b8: s_cbranch_execz 124
    dd 0xbf88ff83    ; 096bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f01    ; 096c0: v_mul_hi_u32 v6, v1, s7
    dd 0xd44c0002, 0x0202020d    ; 096c8: v_cmp_gt_u32_e64 s2, s13, v1
    dd 0x30100282    ; 096d0: v_lshlrev_b32_e32 v8, 2, v1
    dd 0xbf870211    ; 096d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010008, 0x000a1080    ; 096d8: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd72c0009, 0x02001906    ; 096e0: v_mul_lo_u32 v9, v6, s12
    dd 0xbf870112    ; 096e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf411081, 0x00060082, 0x0800080c    ; 096ec: v_dual_add_nc_u32 v12, 1, v6 :: v_dual_lshlrev_b32 v8, 2, v8
    dd 0x4c1a1301    ; 096f8: v_sub_nc_u32_e32 v13, v1, v9
    dd 0xbf880f9f    ; 096fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000008    ; 09700: global_load_b128 v[8:11], v8, s[10:11]
    dd 0xd44b0003, 0x02021a0c    ; 0970c: v_cmp_le_u32_e64 s3, s12, v13
    dd 0x4e1c1a0c    ; 09714: v_subrev_nc_u32_e32 v14, s12, v13
    dd 0xbf870091    ; 09718: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249106, 0x030c010d, 0x0c030e06    ; 0971c: v_dual_cndmask_b32 v6, v6, v12, s3 :: v_dual_cndmask_b32 v12, v13, v14, s3
    dd 0x4a1a0c81    ; 09728: v_add_nc_u32_e32 v13, 1, v6
    dd 0xbf870092    ; 0972c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202180c    ; 09730: v_cmp_le_u32_e64 s3, s12, v12
    dd 0xd5010006, 0x000e1b06    ; 09738: v_cndmask_b32_e64 v6, v6, v13, s3
    dd 0xbf870091    ; 09740: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 09744: v_mul_lo_u32 v12, v6, s12
    dd 0x4c021901    ; 0974c: v_sub_nc_u32_e32 v1, v1, v12
    dd 0xbf870091    ; 09750: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30020285    ; 09754: v_lshlrev_b32_e32 v1, 5, v1
    dd 0xd60b0001, 0x0405ff06, 0x00000300    ; 09758: v_mad_u32_u24 v1, v6, 0x300, v1
    dd 0xbfc00000    ; 09764: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 09768: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0976c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x02080080, 0x08020906    ; 09770: v_dual_cndmask_b32 v6, 0, v8, s2 :: v_dual_cndmask_b32 v8, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0a020b09    ; 0977c: v_dual_cndmask_b32 v9, 0, v10, s2 :: v_dual_cndmask_b32 v10, 0, v11, s2
    dd 0xbf8704a2    ; 09788: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00060088, 0x0c00060b    ; 0978c: v_dual_lshrrev_b32 v11, 8, v6 :: v_dual_lshlrev_b32 v12, 8, v6
    dd 0xbe8200ff, 0x000000ff    ; 09798: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00060002, 0x0640060d    ; 097a0: v_dual_lshrrev_b32 v13, 16, v6 :: v_dual_bitop2_b32 v6, s2, v6 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x0f00080e    ; 097ac: v_dual_lshrrev_b32 v14, 8, v8 :: v_dual_lshlrev_b32 v15, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 097b8: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 097c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x11400810    ; 097c4: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_bitop2_b32 v17, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x13000912    ; 097d0: v_dual_lshrrev_b32 v18, 8, v9 :: v_dual_lshlrev_b32 v19, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 097dc: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400914    ; 097e4: v_dual_lshrrev_b32 v20, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x16000a15    ; 097f0: v_dual_lshrrev_b32 v21, 8, v10 :: v_dual_lshlrev_b32 v22, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 097fc: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09804: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x18400a17    ; 09808: v_dual_lshrrev_b32 v23, 16, v10 :: v_dual_bitop2_b32 v24, s2, v10 bitop3:0x40
    dd 0x361616ff, 0x00ff0000    ; 09814: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570008, 0x0419ff0c, 0x00ff0000    ; 0981c: v_and_or_b32 v8, v12, 0xff0000, v6
    dd 0x360c1cff, 0x00ff0000    ; 09828: v_and_b32_e32 v6, 0xff0000, v14
    dd 0xd657000a, 0x0445ff0f, 0x00ff0000    ; 09830: v_and_or_b32 v10, v15, 0xff0000, v17
    dd 0x361e24ff, 0x00ff0000    ; 0983c: v_and_b32_e32 v15, 0xff0000, v18
    dd 0xd657000c, 0x0425ff13, 0x00ff0000    ; 09844: v_and_or_b32 v12, v19, 0xff0000, v9
    dd 0x36222aff, 0x00ff0000    ; 09850: v_and_b32_e32 v17, 0xff0000, v21
    dd 0xd657000e, 0x0461ff16, 0x00ff0000    ; 09858: v_and_or_b32 v14, v22, 0xff0000, v24
    dd 0xd6570009, 0x042dff0d, 0x000000ff    ; 09864: v_and_or_b32 v9, v13, 0xff, v11
    dd 0xd657000b, 0x0419ff10, 0x000000ff    ; 09870: v_and_or_b32 v11, v16, 0xff, v6
    dd 0xd657000d, 0x043dff14, 0x000000ff    ; 0987c: v_and_or_b32 v13, v20, 0xff, v15
    dd 0xd657000f, 0x0445ff17, 0x000000ff    ; 09888: v_and_or_b32 v15, v23, 0xff, v17
    dd 0xbf882f9f    ; 09894: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000801    ; 09898: ds_store_b128 v1, v[8:11] offset:29696
    dd 0xbf880f9f    ; 098a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c01    ; 098a4: ds_store_b128 v1, v[12:15] offset:29712
    dd 0x8c7e047e    ; 098ac: s_or_b32 exec_lo, exec_lo, s4
    dd 0xd44c0002, 0x02020e0e    ; 098b0: v_cmp_gt_u32_e64 s2, s14, v7
    dd 0xbe832002    ; 098b8: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 098bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02037e    ; 098c0: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa5005c    ; 098c4: s_cbranch_execz 92
    dd 0xbe85007e    ; 098c8: s_mov_b32 s5, exec_lo
    dd 0xbf88ff83    ; 098cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f07    ; 098d0: v_mul_hi_u32 v6, v7, s7
    dd 0xbfc00000    ; 098d8: s_wait_loadcnt 0x0
    dd 0xca520480, 0x02020680    ; 098dc: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0xca520880, 0x04000a80    ; 098e4: v_dual_cndmask_b32 v4, 0, v4 :: v_dual_cndmask_b32 v1, 0, v5
    dd 0xbf870212    ; 098ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf551088, 0x00020088, 0x08000205    ; 098f0: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v8, 8, v2
    dd 0xd72c0009, 0x02001906    ; 098fc: v_mul_lo_u32 v9, v6, s12
    dd 0xbe8300ff, 0x000000ff    ; 09904: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 0990c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0240020a    ; 09910: v_dual_lshrrev_b32 v10, 16, v2 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0c00030b    ; 0991c: v_dual_lshrrev_b32 v11, 8, v3 :: v_dual_lshlrev_b32 v12, 8, v3
    dd 0xbe8300ff, 0x000000ff    ; 09928: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00030003, 0x0340030d    ; 09930: v_dual_lshrrev_b32 v13, 16, v3 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0f00040e    ; 0993c: v_dual_lshrrev_b32 v14, 8, v4 :: v_dual_lshlrev_b32 v15, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 09948: s_mov_b32 s3, 0xff
    dd 0xbf8704a9    ; 09950: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x11400410    ; 09954: v_dual_lshrrev_b32 v16, 16, v4 :: v_dual_bitop2_b32 v17, s3, v4 bitop3:0x40
    dd 0xbe8300ff, 0x00ff0000    ; 09960: s_mov_b32 s3, 0xff0000
    dd 0xcf412081, 0x00060003, 0x05400512    ; 09968: v_dual_add_nc_u32 v18, 1, v6 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09974: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361616ff, 0x00ff0000    ; 09980: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570004, 0x040dff0c, 0x00ff0000    ; 09988: v_and_or_b32 v4, v12, 0xff0000, v3
    dd 0x36181cff, 0x00ff0000    ; 09994: v_and_b32_e32 v12, 0xff0000, v14
    dd 0xd6570008, 0x0445ff0f, 0x00ff0000    ; 0999c: v_and_or_b32 v8, v15, 0xff0000, v17
    dd 0xd6570003, 0x0415ff0a, 0x000000ff    ; 099a8: v_and_or_b32 v3, v10, 0xff, v5
    dd 0xd6570005, 0x042dff0d, 0x000000ff    ; 099b4: v_and_or_b32 v5, v13, 0xff, v11
    dd 0x4c141307    ; 099c0: v_sub_nc_u32_e32 v10, v7, v9
    dd 0xd6570009, 0x0431ff10, 0x000000ff    ; 099c4: v_and_or_b32 v9, v16, 0xff, v12
    dd 0xbf8700b2    ; 099d0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7c96140c    ; 099d4: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x4e16140c    ; 099d8: v_subrev_nc_u32_e32 v11, s12, v10
    dd 0x020c2506    ; 099dc: v_cndmask_b32_e32 v6, v6, v18, vcc_lo
    dd 0xca60170a, 0x0a0a0c81    ; 099e0: v_dual_cndmask_b32 v10, v10, v11 :: v_dual_add_nc_u32 v11, 1, v6
    dd 0xbf870111    ; 099e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c96140c    ; 099ec: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x020c1706    ; 099f0: v_cndmask_b32_e32 v6, v6, v11, vcc_lo
    dd 0xbf870091    ; 099f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000a, 0x02001906    ; 099f8: v_mul_lo_u32 v10, v6, s12
    dd 0x4c0e1507    ; 09a00: v_sub_nc_u32_e32 v7, v7, v10
    dd 0xbf870091    ; 09a04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x300e0e85    ; 09a08: v_lshlrev_b32_e32 v7, 5, v7
    dd 0xd60b0006, 0x041dff06, 0x00000300    ; 09a0c: v_mad_u32_u24 v6, v6, 0x300, v7
    dd 0xbf880f9f    ; 09a18: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000206    ; 09a1c: ds_store_b128 v6, v[2:5] offset:29696
    dd 0xd9347410, 0x00000806    ; 09a24: ds_store_b64 v6, v[8:9] offset:29712
    dd 0xbf88ff83    ; 09a2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0cff, 0x00007400    ; 09a30: v_add_nc_u32_e32 v6, 0x7400, v6
    dd 0x8c7e027e    ; 09a38: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfa00005    ; 09a3c: s_branch 5
    dd 0xbe8200c1    ; 09a40: s_mov_b32 s2, -1
    dd 0xbfa00109    ; 09a44: s_branch 265
    dd 0xbe8600c1    ; 09a48: s_mov_b32 s6, -1
    dd 0xbfa00001    ; 09a4c: s_branch 1
    dd 0xbe850080    ; 09a50: s_mov_b32 s5, 0
    dd 0x8b6a067e    ; 09a54: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa30103    ; 09a58: s_cbranch_vccz 259
    dd 0xbfc00000    ; 09a5c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 09a60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380400ff, 0x00000100    ; 09a64: v_or_b32_e32 v2, 0x100, v0
    dd 0x7c98000d    ; 09a6c: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0x30060082    ; 09a70: v_lshlrev_b32_e32 v3, 2, v0
    dd 0xbe86650c    ; 09a74: s_cvt_f32_u32 s6, s12
    dd 0x81840c80    ; 09a78: s_sub_co_i32 s4, 0, s12
    dd 0xd44c0002, 0x0202040e    ; 09a7c: v_cmp_gt_u32_e64 s2, s14, v2
    dd 0xbf8700a9    ; 09a84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840003, 0x02010006    ; 09a88: v_s_rcp_f32 s3, s6
    dd 0x02060680    ; 09a90: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x30060682    ; 09a94: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf8705c5    ; 09a98: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xa203ff03, 0x4f7ffffe    ; 09a9c: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf880f9f    ; 09aa4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000003    ; 09aa8: global_load_b128 v[8:11], v3, s[10:11]
    dd 0xbe836703    ; 09ab4: s_cvt_u32_f32 s3, s3
    dd 0x96070304    ; 09ab8: s_mul_i32 s7, s4, s3
    dd 0xbf870499    ; 09abc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870703    ; 09ac0: s_mul_hi_u32 s7, s3, s7
    dd 0x81030703    ; 09ac4: s_add_co_i32 s3, s3, s7
    dd 0xbfc50000    ; 09ac8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09acc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0003, 0x02000700    ; 09ad0: v_mul_hi_u32 v3, v0, s3
    dd 0xbf870091    ; 09ad8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0004, 0x02001903    ; 09adc: v_mul_lo_u32 v4, v3, s12
    dd 0xcf414081, 0x00030100, 0x04000405    ; 09ae4: v_dual_add_nc_u32 v5, 1, v3 :: v_dual_sub_nc_u32 v4, v0, v4
    dd 0xbf8700a1    ; 09af0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202080c    ; 09af4: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 09afc: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xcf249103, 0x03050104, 0x04030703    ; 09b00: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0xbf870111    ; 09b0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0a0681    ; 09b10: v_add_nc_u32_e32 v5, 1, v3
    dd 0xd44b0003, 0x0202080c    ; 09b14: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 09b1c: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xbf870091    ; 09b20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249103, 0x03050104, 0x04030703    ; 09b24: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0x30080885    ; 09b30: v_lshlrev_b32_e32 v4, 5, v4
    dd 0xbf870141    ; 09b34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0003, 0x0411ff03, 0x00000300    ; 09b38: v_mad_u32_u24 v3, v3, 0x300, v4
    dd 0xbfc00000    ; 09b44: s_wait_loadcnt 0x0
    dd 0xca521080, 0x04041280    ; 09b48: v_dual_cndmask_b32 v4, 0, v8 :: v_dual_cndmask_b32 v5, 0, v9
    dd 0xca521480, 0x07081680    ; 09b50: v_dual_cndmask_b32 v7, 0, v10 :: v_dual_cndmask_b32 v8, 0, v11
    dd 0xcf551088, 0x00040088, 0x0a000409    ; 09b58: v_dual_lshrrev_b32 v9, 8, v4 :: v_dual_lshlrev_b32 v10, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 09b64: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 09b6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x0440040b    ; 09b70: v_dual_lshrrev_b32 v11, 16, v4 :: v_dual_bitop2_b32 v4, s3, v4 bitop3:0x40
    dd 0xcf551088, 0x00050088, 0x0d00050c    ; 09b7c: v_dual_lshrrev_b32 v12, 8, v5 :: v_dual_lshlrev_b32 v13, 8, v5
    dd 0xbe8300ff, 0x000000ff    ; 09b88: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00050003, 0x0540050f    ; 09b90: v_dual_lshrrev_b32 v15, 16, v5 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xcf551088, 0x00070088, 0x1000070e    ; 09b9c: v_dual_lshrrev_b32 v14, 8, v7 :: v_dual_lshlrev_b32 v16, 8, v7
    dd 0xbe8300ff, 0x000000ff    ; 09ba8: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 09bb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x07400711    ; 09bb4: v_dual_lshrrev_b32 v17, 16, v7 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x13000812    ; 09bc0: v_dual_lshrrev_b32 v18, 8, v8 :: v_dual_lshlrev_b32 v19, 8, v8
    dd 0xbe8300ff, 0x000000ff    ; 09bcc: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00080003, 0x15400814    ; 09bd4: v_dual_lshrrev_b32 v20, 16, v8 :: v_dual_bitop2_b32 v21, s3, v8 bitop3:0x40
    dd 0x361212ff, 0x00ff0000    ; 09be0: v_and_b32_e32 v9, 0xff0000, v9
    dd 0xd6570008, 0x0411ff0a, 0x00ff0000    ; 09be8: v_and_or_b32 v8, v10, 0xff0000, v4
    dd 0x360818ff, 0x00ff0000    ; 09bf4: v_and_b32_e32 v4, 0xff0000, v12
    dd 0xd657000a, 0x0415ff0d, 0x00ff0000    ; 09bfc: v_and_or_b32 v10, v13, 0xff0000, v5
    dd 0x360a1cff, 0x00ff0000    ; 09c08: v_and_b32_e32 v5, 0xff0000, v14
    dd 0xd657000c, 0x041dff10, 0x00ff0000    ; 09c10: v_and_or_b32 v12, v16, 0xff0000, v7
    dd 0x360e24ff, 0x00ff0000    ; 09c1c: v_and_b32_e32 v7, 0xff0000, v18
    dd 0xd657000e, 0x0455ff13, 0x00ff0000    ; 09c24: v_and_or_b32 v14, v19, 0xff0000, v21
    dd 0xd6570009, 0x0425ff0b, 0x000000ff    ; 09c30: v_and_or_b32 v9, v11, 0xff, v9
    dd 0xd657000b, 0x0411ff0f, 0x000000ff    ; 09c3c: v_and_or_b32 v11, v15, 0xff, v4
    dd 0xd657000d, 0x0415ff11, 0x000000ff    ; 09c48: v_and_or_b32 v13, v17, 0xff, v5
    dd 0xd657000f, 0x041dff14, 0x000000ff    ; 09c54: v_and_or_b32 v15, v20, 0xff, v7
    dd 0xbf882f9f    ; 09c60: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000803    ; 09c64: ds_store_b128 v3, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09c6c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c03    ; 09c70: ds_store_b128 v3, v[12:15] offset:29712
    dd 0xbe832002    ; 09c78: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 09c7c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 09c80: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50077    ; 09c84: s_cbranch_execz 119
    dd 0xd6840002, 0x02010006    ; 09c88: v_s_rcp_f32 s2, s6
    dd 0x7c98040d    ; 09c90: v_cmp_gt_u32_e32 vcc_lo, s13, v2
    dd 0x30020482    ; 09c94: v_lshlrev_b32_e32 v1, 2, v2
    dd 0x8c057e05    ; 09c98: s_or_b32 s5, s5, exec_lo
    dd 0xbf870291    ; 09c9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x02020280    ; 09ca0: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xa202ff02, 0x4f7ffffe    ; 09ca4: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf870511    ; 09cac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_2)
    dd 0x30020282    ; 09cb0: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbe826702    ; 09cb4: s_cvt_u32_f32 s2, s2
    dd 0xbf880f87    ; 09cb8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xee05c00a, 0x00000008, 0x00000001    ; 09cbc: global_load_b128 v[8:11], v1, s[10:11]
    dd 0x96040204    ; 09cc8: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 09ccc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 09cd0: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 09cd4: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 09cd8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09cdc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000502    ; 09ce0: v_mul_hi_u32 v1, v2, s2
    dd 0xbf870091    ; 09ce8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0003, 0x02001901    ; 09cec: v_mul_lo_u32 v3, v1, s12
    dd 0xcf414081, 0x00010102, 0x03000304    ; 09cf4: v_dual_add_nc_u32 v4, 1, v1 :: v_dual_sub_nc_u32 v3, v2, v3
    dd 0xbf8700a1    ; 09d00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202060c    ; 09d04: v_cmp_le_u32_e64 s2, s12, v3
    dd 0x4e0a060c    ; 09d0c: v_subrev_nc_u32_e32 v5, s12, v3
    dd 0xcf249101, 0x02040103, 0x03020501    ; 09d10: v_dual_cndmask_b32 v1, v1, v4, s2 :: v_dual_cndmask_b32 v3, v3, v5, s2
    dd 0xbf870111    ; 09d1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a080281    ; 09d20: v_add_nc_u32_e32 v4, 1, v1
    dd 0xd44b0002, 0x0202060c    ; 09d24: v_cmp_le_u32_e64 s2, s12, v3
    dd 0xbf870091    ; 09d2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0901    ; 09d30: v_cndmask_b32_e64 v1, v1, v4, s2
    dd 0xd72c0003, 0x02001901    ; 09d38: v_mul_lo_u32 v3, v1, s12
    dd 0xbf870091    ; 09d40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c040702    ; 09d44: v_sub_nc_u32_e32 v2, v2, v3
    dd 0x30040485    ; 09d48: v_lshlrev_b32_e32 v2, 5, v2
    dd 0xbf8700b1    ; 09d4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0409ff01, 0x00000300    ; 09d50: v_mad_u32_u24 v7, v1, 0x300, v2
    dd 0xbe8200ff, 0x00007400    ; 09d5c: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 09d64: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0806    ; 09d68: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v8, vcc_lo
    dd 0xca521280, 0x03041480    ; 09d74: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_cndmask_b32 v4, 0, v10
    dd 0xbf870002    ; 09d7c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a0b0088, 0x05000201    ; 09d80: v_dual_cndmask_b32 v1, 0, v11, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 09d8c: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 09d98: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09da0: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 09da4: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 09db0: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 09dbc: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09dc4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 09dc8: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 09dd4: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 09de0: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 09de8: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09df0: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 09dfc: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 09e04: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 09e10: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 09e18: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 09e24: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 09e30: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 09e3c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 09e40: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 09e4c: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 09e50: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 09e58: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 09e5c: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 09e64: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe820080    ; 09e68: s_mov_b32 s2, 0
    dd 0xbf870009    ; 09e6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 09e70: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3007d    ; 09e74: s_cbranch_vccz 125
    dd 0xbe83007e    ; 09e78: s_mov_b32 s3, exec_lo
    dd 0x7d98000e    ; 09e7c: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50079    ; 09e80: s_cbranch_execz 121
    dd 0x7c98000d    ; 09e84: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0xbf88ff83    ; 09e88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 09e8c: v_lshlrev_b32_e32 v1, 2, v0
    dd 0xbe82650c    ; 09e90: s_cvt_f32_u32 s2, s12
    dd 0x81840c80    ; 09e94: s_sub_co_i32 s4, 0, s12
    dd 0x8c057e05    ; 09e98: s_or_b32 s5, s5, exec_lo
    dd 0xbf8700a9    ; 09e9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840002, 0x02010002    ; 09ea0: v_s_rcp_f32 s2, s2
    dd 0x02020280    ; 09ea8: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0x30020282    ; 09eac: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbf8705d5    ; 09eb0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_3)
    dd 0xa202ff02, 0x4f7ffffe    ; 09eb4: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbfc00000    ; 09ebc: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 09ec0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000002, 0x00000001    ; 09ec4: global_load_b128 v[2:5], v1, s[10:11]
    dd 0xbe826702    ; 09ed0: s_cvt_u32_f32 s2, s2
    dd 0x96040204    ; 09ed4: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 09ed8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 09edc: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 09ee0: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 09ee4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09ee8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000500    ; 09eec: v_mul_hi_u32 v1, v0, s2
    dd 0xbf870091    ; 09ef4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0006, 0x02001901    ; 09ef8: v_mul_lo_u32 v6, v1, s12
    dd 0xcf414081, 0x00010100, 0x06000607    ; 09f00: v_dual_add_nc_u32 v7, 1, v1 :: v_dual_sub_nc_u32 v6, v0, v6
    dd 0xbf8700a1    ; 09f0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x02020c0c    ; 09f10: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 09f18: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xcf249101, 0x02070106, 0x06020801    ; 09f1c: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0xbf870111    ; 09f28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0e0281    ; 09f2c: v_add_nc_u32_e32 v7, 1, v1
    dd 0xd44b0002, 0x02020c0c    ; 09f30: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 09f38: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xbf870091    ; 09f3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249101, 0x02070106, 0x06020801    ; 09f40: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0x300c0c85    ; 09f4c: v_lshlrev_b32_e32 v6, 5, v6
    dd 0xbf8700b1    ; 09f50: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0419ff01, 0x00000300    ; 09f54: v_mad_u32_u24 v7, v1, 0x300, v6
    dd 0xbe8200ff, 0x00007400    ; 09f60: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 09f68: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0206    ; 09f6c: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v2, vcc_lo
    dd 0xca520680, 0x03040880    ; 09f78: v_dual_cndmask_b32 v3, 0, v3 :: v_dual_cndmask_b32 v4, 0, v4
    dd 0xbf870002    ; 09f80: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a050088, 0x05000201    ; 09f84: v_dual_cndmask_b32 v1, 0, v5, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 09f90: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 09f9c: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09fa4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 09fa8: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 09fb4: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 09fc0: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 09fc8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 09fcc: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 09fd8: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 09fe4: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 09fec: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 09ff4: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 0a000: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 0a008: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 0a014: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 0a01c: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 0a028: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 0a034: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 0a040: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 0a044: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 0a050: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 0a054: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 0a05c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 0a060: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 0a068: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822005    ; 0a06c: s_and_saveexec_b32 s2, s5
    dd 0xbfa50017    ; 0a070: s_cbranch_execz 23
    dd 0xbfc00000    ; 0a074: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a078: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf455088, 0x00010090, 0x03000102    ; 0a07c: v_dual_lshlrev_b32 v2, 8, v1 :: v_dual_lshrrev_b32 v3, 16, v1
    dd 0xbe8300ff, 0x000000ff    ; 0a088: s_mov_b32 s3, 0xff
    dd 0xbf870099    ; 0a090: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552088, 0x00010003, 0x01400104    ; 0a094: v_dual_lshrrev_b32 v4, 8, v1 :: v_dual_bitop2_b32 v1, s3, v1 bitop3:0x40
    dd 0x360808ff, 0x00ff0000    ; 0a0a0: v_and_b32_e32 v4, 0xff0000, v4
    dd 0xbf870112    ; 0a0a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570001, 0x0405ff02, 0x00ff0000    ; 0a0ac: v_and_or_b32 v1, v2, 0xff0000, v1
    dd 0xd6570002, 0x0411ff03, 0x000000ff    ; 0a0b8: v_and_or_b32 v2, v3, 0xff, v4
    dd 0xbf880f9f    ; 0a0c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380706, 0x00020106    ; 0a0c8: ds_store_2addr_b32 v6, v1, v2 offset0:6 offset1:7
    dd 0x8c7e027e    ; 0a0d0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0a0d4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a0d8: s_barrier_signal -1
    dd 0x85028161    ; 0a0dc: s_lshr_b32 s2, s97, 1
    dd 0xbf94ffff    ; 0a0e0: s_barrier_wait 0xffff
    dd 0xbe8c007e    ; 0a0e4: s_mov_b32 s12, exec_lo
    dd 0x7d980002    ; 0a0e8: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa500ae    ; 0a0ec: s_cbranch_execz 174
    dd 0xbf028060    ; 0a0f0: s_cmp_gt_i32 s96, 0
    dd 0xbf88ff83    ; 0a0f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 0a0f8: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x980280c1    ; 0a0fc: s_cselect_b32 s2, -1, 0
    dd 0x8b6a2a7e    ; 0a100: s_and_b32 vcc_lo, exec_lo, s42
    dd 0xbfa3004f    ; 0a104: s_cbranch_vccz 79
    dd 0x8b027e02    ; 0a108: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10082    ; 0a10c: s_cbranch_scc0 130
    dd 0xbe960038    ; 0a110: s_mov_b32 s22, s56
    dd 0x810dc738    ; 0a114: s_add_co_i32 s13, s56, -7
    dd 0x810ec638    ; 0a118: s_add_co_i32 s14, s56, -6
    dd 0x810fc538    ; 0a11c: s_add_co_i32 s15, s56, -5
    dd 0x8110c438    ; 0a120: s_add_co_i32 s16, s56, -4
    dd 0x8111c338    ; 0a124: s_add_co_i32 s17, s56, -3
    dd 0x8112c238    ; 0a128: s_add_co_i32 s18, s56, -2
    dd 0xbfc00000    ; 0a12c: s_wait_loadcnt 0x0
    dd 0x7e080280    ; 0a130: v_mov_b32_e32 v4, 0
    dd 0x8113c138    ; 0a134: s_add_co_i32 s19, s56, -1
    dd 0x7e040280    ; 0a138: v_mov_b32_e32 v2, 0
    dd 0xbe940080    ; 0a13c: s_mov_b32 s20, 0
    dd 0x7e060301    ; 0a140: v_mov_b32_e32 v3, v1
    dd 0xbf061416    ; 0a144: s_cmp_eq_u32 s22, s20
    dd 0xbf880f9f    ; 0a148: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x06000003    ; 0a14c: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:116 offset1:119
    dd 0x986a80c1    ; 0a154: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061413    ; 0a158: s_cmp_eq_u32 s19, s20
    dd 0x02180504    ; 0a15c: v_cndmask_b32_e32 v12, v4, v2, vcc_lo
    dd 0x986a80c1    ; 0a160: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061412    ; 0a164: s_cmp_eq_u32 s18, s20
    dd 0xbf880f9f    ; 0a168: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07d7a, 0x04000003    ; 0a16c: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:122 offset1:125
    dd 0x980280c1    ; 0a174: s_cselect_b32 s2, -1, 0
    dd 0xbf061411    ; 0a178: s_cmp_eq_u32 s17, s20
    dd 0xd8e08380, 0x08000003    ; 0a17c: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0x980380c1    ; 0a184: s_cselect_b32 s3, -1, 0
    dd 0xbf061410    ; 0a188: s_cmp_eq_u32 s16, s20
    dd 0xd8e08986, 0x0a000003    ; 0a18c: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbf88ff83    ; 0a194: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0x00001800    ; 0a198: v_add_nc_u32_e32 v3, 0x1800, v3
    dd 0x980480c1    ; 0a1a0: s_cselect_b32 s4, -1, 0
    dd 0xbf06140f    ; 0a1a4: s_cmp_eq_u32 s15, s20
    dd 0x980580c1    ; 0a1a8: s_cselect_b32 s5, -1, 0
    dd 0xbf06140e    ; 0a1ac: s_cmp_eq_u32 s14, s20
    dd 0xbfc60003    ; 0a1b0: s_wait_dscnt 0x3
    dd 0x4a040506    ; 0a1b4: v_add_nc_u32_e32 v2, v6, v2
    dd 0x980680c1    ; 0a1b8: s_cselect_b32 s6, -1, 0
    dd 0xbf06140d    ; 0a1bc: s_cmp_eq_u32 s13, s20
    dd 0x980780c1    ; 0a1c0: s_cselect_b32 s7, -1, 0
    dd 0xbf8704a1    ; 0a1c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf25010c, 0x6a020107, 0x02000206    ; 0a1c8: v_dual_cndmask_b32 v6, v12, v2, vcc_lo :: v_dual_add_nc_u32 v2, v7, v2
    dd 0x81148814    ; 0a1d4: s_add_co_i32 s20, s20, 8
    dd 0xbf0a2114    ; 0a1d8: s_cmp_lt_u32 s20, s33
    dd 0xbfc60002    ; 0a1dc: s_wait_dscnt 0x2
    dd 0xbf870091    ; 0a1e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250106, 0x02020104, 0x02000206    ; 0a1e4: v_dual_cndmask_b32 v6, v6, v2, s2 :: v_dual_add_nc_u32 v2, v4, v2
    dd 0xcf250106, 0x03020105, 0x02000204    ; 0a1f0: v_dual_cndmask_b32 v4, v6, v2, s3 :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf8700b1    ; 0a1fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120504    ; 0a200: v_cndmask_b32_e64 v4, v4, v2, s4
    dd 0xbfc60001    ; 0a208: s_wait_dscnt 0x1
    dd 0x4a040508    ; 0a20c: v_add_nc_u32_e32 v2, v8, v2
    dd 0xcf250104, 0x05020109, 0x02000204    ; 0a210: v_dual_cndmask_b32 v4, v4, v2, s5 :: v_dual_add_nc_u32 v2, v9, v2
    dd 0xbfc60000    ; 0a21c: s_wait_dscnt 0x0
    dd 0xbf870091    ; 0a220: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250104, 0x0602010a, 0x02000204    ; 0a224: v_dual_cndmask_b32 v4, v4, v2, s6 :: v_dual_add_nc_u32 v2, v10, v2
    dd 0xcf250104, 0x0702010b, 0x02000204    ; 0a230: v_dual_cndmask_b32 v4, v4, v2, s7 :: v_dual_add_nc_u32 v2, v11, v2
    dd 0xbfa2ffc1    ; 0a23c: s_cbranch_scc1 65473
    dd 0xbfa00039    ; 0a240: s_branch 57
    dd 0xbfc00000    ; 0a244: s_wait_loadcnt 0x0
    dd 0x7e040280    ; 0a248: v_mov_b32_e32 v2, 0
    dd 0x8b027e02    ; 0a24c: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10038    ; 0a250: s_cbranch_scc0 56
    dd 0xbe820080    ; 0a254: s_mov_b32 s2, 0
    dd 0xbf8704a9    ; 0a258: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6350003, 0x0405fe02, 0x00000300    ; 0a25c: v_mad_u32 v3, s2, 0x300, v1
    dd 0x81028802    ; 0a268: s_add_co_i32 s2, s2, 8
    dd 0xbf0a2102    ; 0a26c: s_cmp_lt_u32 s2, s33
    dd 0xbf880f9f    ; 0a270: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x04000003    ; 0a274: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:116 offset1:119
    dd 0xd8e07d7a, 0x06000003    ; 0a27c: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:122 offset1:125
    dd 0xd8e08380, 0x08000003    ; 0a284: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0xd8e08986, 0x0a000003    ; 0a28c: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbfc60003    ; 0a294: s_wait_dscnt 0x3
    dd 0x4a080504    ; 0a298: v_add_nc_u32_e32 v4, v4, v2
    dd 0xbf880f9f    ; 0a29c: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7774, 0x00040203    ; 0a2a0: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:116 offset1:119
    dd 0xbf88ff83    ; 0a2a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040905    ; 0a2ac: v_add_nc_u32_e32 v2, v5, v4
    dd 0xbfc60003    ; 0a2b0: s_wait_dscnt 0x3
    dd 0xbf870001    ; 0a2b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080506    ; 0a2b8: v_add_nc_u32_e32 v4, v6, v2
    dd 0xbf880f9f    ; 0a2bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7d7a, 0x00040203    ; 0a2c0: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:122 offset1:125
    dd 0xbf88ff83    ; 0a2c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040907    ; 0a2cc: v_add_nc_u32_e32 v2, v7, v4
    dd 0xbfc60003    ; 0a2d0: s_wait_dscnt 0x3
    dd 0xbf870001    ; 0a2d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080508    ; 0a2d8: v_add_nc_u32_e32 v4, v8, v2
    dd 0xbf880f9f    ; 0a2dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8380, 0x00040203    ; 0a2e0: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:128 offset1:131
    dd 0xbf88ff83    ; 0a2e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040909    ; 0a2ec: v_add_nc_u32_e32 v2, v9, v4
    dd 0xbfc60003    ; 0a2f0: s_wait_dscnt 0x3
    dd 0xbf870001    ; 0a2f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a08050a    ; 0a2f8: v_add_nc_u32_e32 v4, v10, v2
    dd 0xbf880f9f    ; 0a2fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8986, 0x00040203    ; 0a300: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:134 offset1:137
    dd 0xbf88ff83    ; 0a308: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a04090b    ; 0a30c: v_add_nc_u32_e32 v2, v11, v4
    dd 0xbfa2ffd1    ; 0a310: s_cbranch_scc1 65489
    dd 0xbfa00007    ; 0a314: s_branch 7
    dd 0xbfc00000    ; 0a318: s_wait_loadcnt 0x0
    dd 0xcf208080, 0x00000080, 0x04000002    ; 0a31c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 0a328: s_wait_alu depctr_va_vdst(0)
    dd 0xd8347400, 0x00000401    ; 0a32c: ds_store_b32 v1, v4 offset:29696
    dd 0xbe8200ff, 0x0000ffff    ; 0a334: s_mov_b32 s2, 0xffff
    dd 0xbf88ff83    ; 0a33c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452082, 0x00000002, 0x03400201    ; 0a340: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v3, s2, v2 bitop3:0x40
    dd 0xbe8200ff, 0x00013400    ; 0a34c: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0a354: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020002, 0x05540104    ; 0a358: v_dual_lshrrev_b32 v4, 16, v2 :: v_dual_bitop2_b32 v5, s2, v1 bitop3:0x54
    dd 0x4a0202ff, 0x00013700    ; 0a364: v_add_nc_u32_e32 v1, 0x13700, v1
    dd 0xbf8700d2    ; 0a36c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xcf41008f, 0x0004008f, 0x03000304    ; 0a370: v_dual_add_nc_u32 v4, 15, v4 :: v_dual_add_nc_u32 v3, 15, v3
    dd 0xbf882f9f    ; 0a37c: s_wait_alu depctr_va_vdst(2)
    dd 0xd8340000, 0x00000205    ; 0a380: ds_store_b32 v5, v2
    dd 0xbf88ff83    ; 0a388: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555084, 0x00040084, 0x03000302    ; 0a38c: v_dual_lshrrev_b32 v2, 4, v4 :: v_dual_lshrrev_b32 v3, 4, v3
    dd 0x7f063902    ; 0a398: v_mov_b16_e32 v3.h, v2.l
    dd 0xbf880f9f    ; 0a39c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000301    ; 0a3a0: ds_store_b32 v1, v3
    dd 0x8c7e0c7e    ; 0a3a8: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 0a3ac: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a3b0: s_barrier_signal -1
    dd 0xbe870080    ; 0a3b4: s_mov_b32 s7, 0
    dd 0xbf068038    ; 0a3b8: s_cmp_eq_u32 s56, 0
    dd 0xbe8200c1    ; 0a3bc: s_mov_b32 s2, -1
    dd 0x980380c1    ; 0a3c0: s_cselect_b32 s3, -1, 0
    dd 0x8d04c12a    ; 0a3c4: s_xor_b32 s4, s42, -1
    dd 0x8b6a1d7e    ; 0a3c8: s_and_b32 vcc_lo, exec_lo, s29
    dd 0x8c0c0403    ; 0a3cc: s_or_b32 s12, s3, s4
    dd 0xbf94ffff    ; 0a3d0: s_barrier_wait 0xffff
    dd 0xbfa402e3    ; 0a3d4: s_cbranch_vccnz 739
    dd 0x8b6a027e    ; 0a3d8: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa300b1    ; 0a3dc: s_cbranch_vccz 177
    dd 0xd44c0002, 0x020200a0    ; 0a3e0: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x8b6a2b7e    ; 0a3e8: s_and_b32 vcc_lo, exec_lo, s43
    dd 0xbfa407e5    ; 0a3ec: s_cbranch_vccnz 2021
    dd 0xbfa500ac    ; 0a3f0: s_cbranch_execz 172
    dd 0xbe862002    ; 0a3f4: s_and_saveexec_b32 s6, s2
    dd 0xbfa500a9    ; 0a3f8: s_cbranch_execz 169
    dd 0xbf88ff83    ; 0a3fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0001, 0x03fd3100, 0x00013700    ; 0a400: v_mad_u32_u24 v1, v0, 24, 0x13700
    dd 0xbfc00000    ; 0a40c: s_wait_loadcnt 0x0
    dd 0x30040082    ; 0a410: v_lshlrev_b32_e32 v2, 2, v0
    dd 0x7c920081    ; 0a414: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490002, 0x02020083    ; 0a418: v_cmp_lt_u32_e64 s2, 3, v0
    dd 0xd4490003, 0x02020087    ; 0a420: v_cmp_lt_u32_e64 s3, 7, v0
    dd 0xd4490004, 0x0202008f    ; 0a428: v_cmp_lt_u32_e64 s4, 15, v0
    dd 0xd60b0008, 0x03fd3100, 0x00013a00    ; 0a430: v_mad_u32_u24 v8, v0, 24, 0x13a00
    dd 0xd44a0005, 0x0202009f    ; 0a43c: v_cmp_eq_u32_e64 s5, 31, v0
    dd 0x4a0604ff, 0x0000007c    ; 0a444: v_add_nc_u32_e32 v3, 0x7c, v2
    dd 0x4a0804ff, 0x00000078    ; 0a44c: v_add_nc_u32_e32 v4, 0x78, v2
    dd 0x4a0a04ff, 0x00000070    ; 0a454: v_add_nc_u32_e32 v5, 0x70, v2
    dd 0xbe8d00ff, 0x00000060    ; 0a45c: s_mov_b32 s13, 0x60
    dd 0xbf870249    ; 0a464: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf41200d, 0x000200c0, 0x09140206    ; 0a468: v_dual_add_nc_u32 v6, s13, v2 :: v_dual_bitop2_b32 v9, 64, v2 bitop3:0x14
    dd 0x361406ff, 0x0000007c    ; 0a474: v_and_b32_e32 v10, 0x7c, v3
    dd 0x361608ff, 0x0000007c    ; 0a47c: v_and_b32_e32 v11, 0x7c, v4
    dd 0x36180aff, 0x0000007c    ; 0a484: v_and_b32_e32 v12, 0x7c, v5
    dd 0x361a0cff, 0x0000007c    ; 0a48c: v_and_b32_e32 v13, 0x7c, v6
    dd 0xbf881f9f    ; 0a494: s_wait_alu depctr_va_vdst(1)
    dd 0xd9dc0100, 0x02000001    ; 0a498: ds_load_2addr_b64 v[2:5], v1 offset1:1
    dd 0xbf880f9f    ; 0a4a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80010, 0x06000001    ; 0a4a4: ds_load_b64 v[6:7], v1 offset:16
    dd 0x91077e07    ; 0a4ac: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b050c05    ; 0a4b0: s_and_b32 s5, s5, s12
    dd 0xbf870009    ; 0a4b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c070507    ; 0a4b8: s_or_b32 s7, s7, s5
    dd 0xbfc60001    ; 0a4bc: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0a4c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555090, 0x00020090, 0x0e000301    ; 0a4c4: v_dual_lshrrev_b32 v1, 16, v2 :: v_dual_lshrrev_b32 v14, 16, v3
    dd 0xcf555090, 0x00040090, 0x1000050f    ; 0a4d0: v_dual_lshrrev_b32 v15, 16, v4 :: v_dual_lshrrev_b32 v16, 16, v5
    dd 0x362204ff, 0x0000ffff    ; 0a4dc: v_and_b32_e32 v17, 0xffff, v2
    dd 0x360606ff, 0x0000ffff    ; 0a4e4: v_and_b32_e32 v3, 0xffff, v3
    dd 0x360808ff, 0x0000ffff    ; 0a4ec: v_and_b32_e32 v4, 0xffff, v4
    dd 0xbe8500ff, 0x0000ffff    ; 0a4f4: s_mov_b32 s5, 0xffff
    dd 0xbfc60000    ; 0a4fc: s_wait_dscnt 0x0
    dd 0xcf552090, 0x00060005, 0x05400512    ; 0a500: v_dual_lshrrev_b32 v18, 16, v6 :: v_dual_bitop2_b32 v5, s5, v5 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0a50c: s_mov_b32 s5, 0xffff
    dd 0xbf8704a9    ; 0a514: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070005, 0x06400613    ; 0a518: v_dual_lshrrev_b32 v19, 16, v7 :: v_dual_bitop2_b32 v6, s5, v6 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0a524: s_mov_b32 s5, 0xffff
    dd 0xcf412101, 0x00110005, 0x07400711    ; 0a52c: v_dual_add_nc_u32 v17, v1, v17 :: v_dual_bitop2_b32 v7, s5, v7 bitop3:0x40
    dd 0xbf870091    ; 0a538: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a060711    ; 0a53c: v_add_nc_u32_e32 v3, v17, v3
    dd 0x4a1c1d03    ; 0a540: v_add_nc_u32_e32 v14, v3, v14
    dd 0xbf870091    ; 0a544: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a08090e    ; 0a548: v_add_nc_u32_e32 v4, v14, v4
    dd 0x4a1e1f04    ; 0a54c: v_add_nc_u32_e32 v15, v4, v15
    dd 0xbf870091    ; 0a550: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0a0b0f    ; 0a554: v_add_nc_u32_e32 v5, v15, v5
    dd 0x4a202105    ; 0a558: v_add_nc_u32_e32 v16, v5, v16
    dd 0xbf870091    ; 0a55c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0c0d10    ; 0a560: v_add_nc_u32_e32 v6, v16, v6
    dd 0x4a242506    ; 0a564: v_add_nc_u32_e32 v18, v6, v18
    dd 0xbf870091    ; 0a568: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f12    ; 0a56c: v_add_nc_u32_e32 v7, v18, v7
    dd 0x4a262707    ; 0a570: v_add_nc_u32_e32 v19, v7, v19
    dd 0xbf880f9f    ; 0a574: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0100130a    ; 0a578: ds_bpermute_b32 v1, v10, v19
    dd 0xbfc60000    ; 0a580: s_wait_dscnt 0x0
    dd 0xd5010001, 0x00010101    ; 0a584: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0a58c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a022701    ; 0a590: v_add_nc_u32_e32 v1, v1, v19
    dd 0xbf880f83    ; 0a594: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x0a00010b    ; 0a598: ds_bpermute_b32 v10, v11, v1
    dd 0xbfc60000    ; 0a5a0: s_wait_dscnt 0x0
    dd 0x02141480    ; 0a5a4: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0xbf88ff83    ; 0a5a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a5ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a5b0: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a5b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010c    ; 0a5b8: ds_bpermute_b32 v10, v12, v1
    dd 0xbfc60000    ; 0a5c0: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000a1480    ; 0a5c4: v_cndmask_b32_e64 v10, 0, v10, s2
    dd 0xbf88ff83    ; 0a5cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a5d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a5d4: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a5d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010d    ; 0a5dc: ds_bpermute_b32 v10, v13, v1
    dd 0xbfc60000    ; 0a5e4: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000e1480    ; 0a5e8: v_cndmask_b32_e64 v10, 0, v10, s3
    dd 0xbf88ff83    ; 0a5f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0a5f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0a5f8: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0a5fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x09000109    ; 0a600: ds_bpermute_b32 v9, v9, v1
    dd 0xbfc60000    ; 0a608: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0a60c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010009, 0x00121280    ; 0a610: v_cndmask_b32_e64 v9, 0, v9, s4
    dd 0xbf870091    ; 0a618: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020309    ; 0a61c: v_add_nc_u32_e32 v1, v9, v1
    dd 0x4c122701    ; 0a620: v_sub_nc_u32_e32 v9, v1, v19
    dd 0xbf870111    ; 0a624: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7034002, 0x02021302    ; 0a628: v_add_nc_u16 v2.h, v2.l, v9.l op_sel:[0,0,1]
    dd 0xcf410109, 0x00110109, 0x0300030a    ; 0a630: v_dual_add_nc_u32 v10, v9, v17 :: v_dual_add_nc_u32 v3, v9, v3
    dd 0xcf410109, 0x000e0109, 0x0400040b    ; 0a63c: v_dual_add_nc_u32 v11, v9, v14 :: v_dual_add_nc_u32 v4, v9, v4
    dd 0x4a181f09    ; 0a648: v_add_nc_u32_e32 v12, v9, v15
    dd 0x7e043909    ; 0a64c: v_mov_b16_e32 v2.l, v9.l
    dd 0x4a0a0b09    ; 0a650: v_add_nc_u32_e32 v5, v9, v5
    dd 0x7f143903    ; 0a654: v_mov_b16_e32 v10.h, v3.l
    dd 0x4a062109    ; 0a658: v_add_nc_u32_e32 v3, v9, v16
    dd 0x7f163904    ; 0a65c: v_mov_b16_e32 v11.h, v4.l
    dd 0x4a080d09    ; 0a660: v_add_nc_u32_e32 v4, v9, v6
    dd 0x7f183905    ; 0a664: v_mov_b16_e32 v12.h, v5.l
    dd 0xcf410109, 0x00120109, 0x06000705    ; 0a668: v_dual_add_nc_u32 v5, v9, v18 :: v_dual_add_nc_u32 v6, v9, v7
    dd 0xbf883f9f    ; 0a674: s_wait_alu depctr_va_vdst(3)
    dd 0xd8380201, 0x000b0a08    ; 0a678: ds_store_2addr_b32 v8, v10, v11 offset0:1 offset1:2
    dd 0x7f063904    ; 0a680: v_mov_b16_e32 v3.h, v4.l
    dd 0x7f0a3906    ; 0a684: v_mov_b16_e32 v5.h, v6.l
    dd 0xbf881f9f    ; 0a688: s_wait_alu depctr_va_vdst(1)
    dd 0xd8380403, 0x00030c08    ; 0a68c: ds_store_2addr_b32 v8, v12, v3 offset0:3 offset1:4
    dd 0xbf880f9f    ; 0a694: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380500, 0x00050208    ; 0a698: ds_store_2addr_b32 v8, v2, v5 offset1:5
    dd 0x8c7e067e    ; 0a6a0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe822007    ; 0a6a4: s_and_saveexec_b32 s2, s7
    dd 0xbfa50009    ; 0a6a8: s_cbranch_execz 9
    dd 0xbfc00000    ; 0a6ac: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a6b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 0a6b4: v_mov_b32_e32 v2, 0
    dd 0x7c9c0263    ; 0a6b8: v_cmp_ge_u32_e32 vcc_lo, s99, v1
    dd 0x020202c1    ; 0a6bc: v_cndmask_b32_e32 v1, -1, v1, vcc_lo
    dd 0xbf880f9f    ; 0a6c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee068064, 0x00800000, 0x00000002    ; 0a6c4: global_store_b32 v2, v1, s[100:101]
    dd 0xbfc50000    ; 0a6d0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0a6d4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0a6d8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a6dc: s_barrier_signal -1
    dd 0x84058161    ; 0a6e0: s_lshl_b32 s5, s97, 1
    dd 0xbf870009    ; 0a6e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8104ff05, 0x000139fe    ; 0a6e8: s_add_co_i32 s4, s5, 0x139fe
    dd 0x8105ff05, 0x000136fe    ; 0a6f0: s_add_co_i32 s5, s5, 0x136fe
    dd 0xbfc00000    ; 0a6f8: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a6fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100004, 0x01020005    ; 0a700: v_dual_mov_b32 v1, s4 :: v_dual_mov_b32 v2, s5
    dd 0xbf94ffff    ; 0a708: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0a70c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x02000002    ; 0a710: ds_load_u16 v2, v2
    dd 0xd8f00000, 0x01000001    ; 0a718: ds_load_u16 v1, v1
    dd 0xbfc60001    ; 0a720: s_wait_dscnt 0x1
    dd 0x7e040502    ; 0a724: v_readfirstlane_b32 s2, v2
    dd 0xbfc60000    ; 0a728: s_wait_dscnt 0x0
    dd 0x7e060501    ; 0a72c: v_readfirstlane_b32 s3, v1
    dd 0x81020302    ; 0a730: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 0a734: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf086302    ; 0a738: s_cmp_gt_u32 s2, s99
    dd 0x980380c1    ; 0a73c: s_cselect_b32 s3, -1, 0
    dd 0x8b067e2a    ; 0a740: s_and_b32 s6, s42, exec_lo
    dd 0xbfa10223    ; 0a744: s_cbranch_scc0 547
    dd 0x8f000301    ; 0a748: s_nor_b32 s0, s1, s3
    dd 0xbf870009    ; 0a74c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe812000    ; 0a750: s_and_saveexec_b32 s1, s0
    dd 0xbfa508ba    ; 0a754: s_cbranch_execz 2234
    dd 0xd635000e, 0x0400c41a    ; 0a758: v_mad_u32 v14, s26, s98, v0
    dd 0x8100ff62, 0x0001ffff    ; 0a760: s_add_co_i32 s0, s98, 0x1ffff
    dd 0xbe816562    ; 0a768: s_cvt_f32_u32 s1, s98
    dd 0x81826280    ; 0a76c: s_sub_co_i32 s2, 0, s98
    dd 0xca220080, 0x03000082    ; 0a770: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v0, 2, v0
    dd 0xbf8700a9    ; 0a778: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840001, 0x02010001    ; 0a77c: v_s_rcp_f32 s1, s1
    dd 0xbf88ff83    ; 0a784: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00011c00    ; 0a788: v_or_b32_e32 v1, 0x11c00, v0
    dd 0x4a0400ff, 0x00011f00    ; 0a790: v_add_nc_u32_e32 v2, 0x11f00, v0
    dd 0x4a0800ff, 0x00011d80    ; 0a798: v_add_nc_u32_e32 v4, 0x11d80, v0
    dd 0xbf870005    ; 0a7a0: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xa201ff01, 0x4f7ffffe    ; 0a7a4: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf880f9f    ; 0a7ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x00000001    ; 0a7b0: ds_load_b32 v0, v1
    dd 0xd8d80000, 0x02000002    ; 0a7b8: ds_load_b32 v2, v2
    dd 0xd8d80000, 0x0f000004    ; 0a7c0: ds_load_b32 v15, v4
    dd 0xbe816701    ; 0a7c8: s_cvt_u32_f32 s1, s1
    dd 0xbf87049b    ; 0a7cc: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96020102    ; 0a7d0: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 0a7d4: s_mul_hi_u32 s2, s1, s2
    dd 0xbf870499    ; 0a7d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81010201    ; 0a7dc: s_add_co_i32 s1, s1, s2
    dd 0x96810100    ; 0a7e0: s_mul_hi_u32 s1, s0, s1
    dd 0xbf8704b9    ; 0a7e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96026201    ; 0a7e8: s_mul_i32 s2, s1, s98
    dd 0x81038101    ; 0a7ec: s_add_co_i32 s3, s1, 1
    dd 0x81800200    ; 0a7f0: s_sub_co_i32 s0, s0, s2
    dd 0x81826200    ; 0a7f4: s_sub_co_i32 s2, s0, s98
    dd 0xbfc60002    ; 0a7f8: s_wait_dscnt 0x2
    dd 0xbf88ff8b    ; 0a7fc: s_wait_alu depctr_vm_vsrc(2)
    dd 0x30020081    ; 0a800: v_lshlrev_b32_e32 v1, 1, v0
    dd 0xbf096200    ; 0a804: s_cmp_ge_u32 s0, s98
    dd 0x98010103    ; 0a808: s_cselect_b32 s1, s3, s1
    dd 0x98000002    ; 0a80c: s_cselect_b32 s0, s2, s0
    dd 0xbf88ff83    ; 0a810: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0802ff, 0x00013a00    ; 0a814: v_add_nc_u32_e32 v4, 0x13a00, v1
    dd 0xbf881f9f    ; 0a81c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x05000001    ; 0a820: ds_load_u16 v5, v1 offset:29696
    dd 0x81028101    ; 0a828: s_add_co_i32 s2, s1, 1
    dd 0xbf096200    ; 0a82c: s_cmp_ge_u32 s0, s98
    dd 0xbf880f9f    ; 0a830: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x06000004    ; 0a834: ds_load_u16 v6, v4
    dd 0x98000102    ; 0a83c: s_cselect_b32 s0, s2, s1
    dd 0xbf88ff83    ; 0a840: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0004, 0x02021c00    ; 0a844: v_mul_lo_u32 v4, s0, v14
    dd 0xbfc60001    ; 0a84c: s_wait_dscnt 0x1
    dd 0xbf870091    ; 0a850: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550091, 0x00040102, 0x05000504    ; 0a854: v_dual_lshrrev_b32 v4, 17, v4 :: v_dual_add_nc_u32 v5, v2, v5
    dd 0xcf552084, 0x0005008f, 0x10400502    ; 0a860: v_dual_lshrrev_b32 v2, 4, v5 :: v_dual_bitop2_b32 v16, 15, v5 bitop3:0x40
    dd 0xbfc60000    ; 0a86c: s_wait_dscnt 0x0
    dd 0xbf870091    ; 0a870: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040d02    ; 0a874: v_add_nc_u32_e32 v2, v2, v6
    dd 0xd6fa000c, 0x0179ff02, 0x000000d0    ; 0a878: v_mad_nc_u64_u32 v[12:13], v2, 0xd0, s[94:95]
    dd 0xbe84007e    ; 0a884: s_mov_b32 s4, exec_lo
    dd 0x7d942080    ; 0a888: v_cmpx_eq_u32_e32 0, v16
    dd 0xbfa5006f    ; 0a88c: s_cbranch_execz 111
    dd 0x4a0202ff, 0x00013400    ; 0a890: v_add_nc_u32_e32 v1, 0x13400, v1
    dd 0xbf880f9f    ; 0a898: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0a89c: ds_load_u16 v1, v1
    dd 0xbfc60000    ; 0a8a4: s_wait_dscnt 0x0
    dd 0x4c100b01    ; 0a8a8: v_sub_nc_u32_e32 v8, v1, v5
    dd 0xbf870001    ; 0a8ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981090    ; 0a8b0: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbf88ff83    ; 0a8b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26021090    ; 0a8b8: v_min_u32_e32 v1, 16, v8
    dd 0xbf880f9f    ; 0a8bc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000000c    ; 0a8c0: global_store_b128 v[12:13], v[0:3], off
    dd 0xbfc50000    ; 0a8cc: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0a8d0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 0a8d4: s_cbranch_execz 93
    dd 0xbf88ff83    ; 0a8d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a000283    ; 0a8dc: v_add_nc_u32_e32 v0, 3, v1
    dd 0xbf8700a1    ; 0a8e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3612009c    ; 0a8e4: v_and_b32_e32 v9, 28, v0
    dd 0xbe80007e    ; 0a8e8: s_mov_b32 s0, exec_lo
    dd 0x7d980309    ; 0a8ec: v_cmpx_gt_u32_e32 v9, v1
    dd 0xbfa50022    ; 0a8f0: s_cbranch_execz 34
    dd 0x4c0a0309    ; 0a8f4: v_sub_nc_u32_e32 v5, v9, v1
    dd 0x7c981090    ; 0a8f8: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e020280    ; 0a8fc: v_mov_b32_e32 v1, 0
    dd 0xbe810080    ; 0a900: s_mov_b32 s1, 0
    dd 0x02001090    ; 0a904: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbf870091    ; 0a908: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30000082    ; 0a90c: v_lshlrev_b32_e32 v0, 2, v0
    dd 0xd6fa0006, 0x0401ff02, 0x000000d0    ; 0a910: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0a91c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c5e    ; 0a920: v_add_nc_u64_e32 v[6:7], s[94:95], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 0a924: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 0a92c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0a930: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0xffffc006    ; 0a934: global_store_b32 v[6:7], v4, off offset:-64
    dd 0xee06807c, 0x00800000, 0x00000006    ; 0a940: global_store_b32 v[6:7], v1, off
    dd 0xee06807c, 0x00800000, 0x00004006    ; 0a94c: global_store_b32 v[6:7], v1, off offset:64
    dd 0xbfc50000    ; 0a958: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a95c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 0a960: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0x4a0a0ac1    ; 0a964: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf8704a1    ; 0a968: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940a80    ; 0a96c: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c01016a    ; 0a970: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 0a974: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 0a978: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 0a97c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c981290    ; 0a980: v_cmp_gt_u32_e32 vcc_lo, 16, v9
    dd 0x8b7e6a7e    ; 0a984: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 0a988: s_cbranch_execz 48
    dd 0xcf210104, 0x000000c4, 0x11000905    ; 0a98c: v_dual_mov_b32 v5, v4 :: v_dual_add_nc_u32 v17, -4, v9
    dd 0x7e0c0304    ; 0a998: v_mov_b32_e32 v6, v4
    dd 0x7c981090    ; 0a99c: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xcf208104, 0x00000080, 0x01000007    ; 0a9a0: v_dual_mov_b32 v7, v4 :: v_dual_mov_b32 v1, 0
    dd 0xbe800080    ; 0a9ac: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 0a9b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 0a9b4: s_mov_b32 s1, s0
    dd 0x02001090    ; 0a9b8: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbe820000    ; 0a9bc: s_mov_b32 s2, s0
    dd 0xbe830000    ; 0a9c0: s_mov_b32 s3, s0
    dd 0x7e143a02    ; 0a9c4: v_mov_b64_e32 v[10:11], s[2:3]
    dd 0x7e103a00    ; 0a9c8: v_mov_b64_e32 v[8:9], s[0:1]
    dd 0xd6460000, 0x02310500    ; 0a9cc: v_lshl_add_u32 v0, v0, 2, 12
    dd 0xbf870091    ; 0a9d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360000ff, 0x000000f0    ; 0a9d8: v_and_b32_e32 v0, 0xf0, v0
    dd 0xd6fa0000, 0x0401ff02, 0x000000d0    ; 0a9e0: v_mad_nc_u64_u32 v[0:1], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0a9ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5000005e    ; 0a9f0: v_add_nc_u64_e32 v[0:1], s[94:95], v[0:1]
    dd 0x500000ff, 0x00000050    ; 0a9f4: v_add_nc_u64_e32 v[0:1], 0x50, v[0:1]
    dd 0xbf880f9f    ; 0a9fc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0aa00: s_clause 0x2
    dd 0xee07407c, 0x02000000, 0xffffc000    ; 0aa04: global_store_b128 v[0:1], v[4:7], off offset:-64
    dd 0xee07407c, 0x04000000, 0x00000000    ; 0aa10: global_store_b128 v[0:1], v[8:11], off
    dd 0xee07407c, 0x04000000, 0x00004000    ; 0aa1c: global_store_b128 v[0:1], v[8:11], off offset:64
    dd 0xbfc50000    ; 0aa28: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0aa2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50000090    ; 0aa30: v_add_nc_u64_e32 v[0:1], 16, v[0:1]
    dd 0x4a222284    ; 0aa34: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0aa38: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0aa3c: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c00006a    ; 0aa40: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 0aa44: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 0aa48: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 0aa4c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0aa50: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042082    ; 0aa54: v_lshlrev_b32_e32 v2, 2, v16
    dd 0xbf870001    ; 0aa58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5000050c    ; 0aa5c: v_add_nc_u64_e32 v[0:1], v[12:13], v[2:3]
    dd 0xbf880f9f    ; 0aa60: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0aa64: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0x00001000    ; 0aa68: global_store_b32 v[0:1], v4, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005000    ; 0aa74: global_store_b32 v[0:1], v15, off offset:80
    dd 0xee06807c, 0x07000000, 0x00009000    ; 0aa80: global_store_b32 v[0:1], v14, off offset:144
    dd 0xbfb60003    ; 0aa8c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0aa90: s_endpgm
    dd 0xbe804ec1    ; 0aa94: s_barrier_signal -1
    dd 0xbf94ffff    ; 0aa98: s_barrier_wait 0xffff
    dd 0xbe92007e    ; 0aa9c: s_mov_b32 s18, exec_lo
    dd 0x7d880039    ; 0aaa0: v_cmpx_gt_i32_e32 s57, v0
    dd 0xbfa50635    ; 0aaa4: s_cbranch_execz 1589
    dd 0xbf88ff83    ; 0aaa8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf40801a, 0x00000080, 0x10000002    ; 0aaac: v_dual_add_nc_u32 v2, s26, v0 :: v_dual_mov_b32 v16, 0
    dd 0x7e220280    ; 0aab8: v_mov_b32_e32 v17, 0
    dd 0xbe950080    ; 0aabc: s_mov_b32 s21, 0
    dd 0xbf870002    ; 0aac0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000e, 0x0200c302    ; 0aac4: v_mad_nc_u64_u32 v[14:15], v2, s97, 0
    dd 0xbe940015    ; 0aacc: s_mov_b32 s20, s21
    dd 0xbe960015    ; 0aad0: s_mov_b32 s22, s21
    dd 0xbe970015    ; 0aad4: s_mov_b32 s23, s21
    dd 0xbe980015    ; 0aad8: s_mov_b32 s24, s21
    dd 0xbe990015    ; 0aadc: s_mov_b32 s25, s21
    dd 0x3410049f    ; 0aae0: v_ashrrev_i32_e32 v8, 31, v2
    dd 0x7e043a14    ; 0aae4: v_mov_b64_e32 v[2:3], s[20:21]
    dd 0x7e083a16    ; 0aae8: v_mov_b64_e32 v[4:5], s[22:23]
    dd 0x7e0c3a18    ; 0aaec: v_mov_b64_e32 v[6:7], s[24:25]
    dd 0xbf870114    ; 0aaf0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd635000f, 0x043cc308    ; 0aaf4: v_mad_u32 v15, v8, s97, v15
    dd 0x7e183b06    ; 0aafc: v_mov_b64_e32 v[12:13], v[6:7]
    dd 0xbf870224    ; 0ab00: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e143b04    ; 0ab04: v_mov_b64_e32 v[10:11], v[4:5]
    dd 0x7e103b02    ; 0ab08: v_mov_b64_e32 v[8:9], v[2:3]
    dd 0xd652000e, 0x0159050e    ; 0ab0c: v_lshl_add_u64 v[14:15], v[14:15], 2, s[86:87]
    dd 0xbfa0002a    ; 0ab14: s_branch 42
    dd 0x8c7e167e    ; 0ab18: s_or_b32 exec_lo, exec_lo, s22
    dd 0xd5010014, 0x01a90280    ; 0ab1c: v_cndmask_b32_e64 v20, 0, 1, vcc_lo
    dd 0x7c942685    ; 0ab24: v_cmp_eq_u32_e32 vcc_lo, 5, v19
    dd 0xd44a0001, 0x02022684    ; 0ab28: v_cmp_eq_u32_e64 s1, 4, v19
    dd 0xd44a0002, 0x02022683    ; 0ab30: v_cmp_eq_u32_e64 s2, 3, v19
    dd 0xd44a0003, 0x02022682    ; 0ab38: v_cmp_eq_u32_e64 s3, 2, v19
    dd 0xd44a0004, 0x02022681    ; 0ab40: v_cmp_eq_u32_e64 s4, 1, v19
    dd 0xd44a0005, 0x02022680    ; 0ab48: v_cmp_eq_u32_e64 s5, 0, v19
    dd 0x4a262911    ; 0ab50: v_add_nc_u32_e32 v19, v17, v20
    dd 0xcf24910d, 0x6a12010c, 0x0c01120d    ; 0ab54: v_dual_cndmask_b32 v13, v13, v18, vcc_lo :: v_dual_cndmask_b32 v12, v12, v18, s1
    dd 0xcf24910b, 0x0212010a, 0x0a03120b    ; 0ab60: v_dual_cndmask_b32 v11, v11, v18, s2 :: v_dual_cndmask_b32 v10, v10, v18, s3
    dd 0xbf870004    ; 0ab6c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249109, 0x04120108, 0x08051209    ; 0ab70: v_dual_cndmask_b32 v9, v9, v18, s4 :: v_dual_cndmask_b32 v8, v8, v18, s5
    dd 0xd5010007, 0x01a82907    ; 0ab7c: v_cndmask_b32_e64 v7, v7, s20, vcc_lo
    dd 0xd5010006, 0x00042906    ; 0ab84: v_cndmask_b32_e64 v6, v6, s20, s1
    dd 0xd5010005, 0x00082905    ; 0ab8c: v_cndmask_b32_e64 v5, v5, s20, s2
    dd 0xd5010004, 0x000c2904    ; 0ab94: v_cndmask_b32_e64 v4, v4, s20, s3
    dd 0xd5010003, 0x00102903    ; 0ab9c: v_cndmask_b32_e64 v3, v3, s20, s4
    dd 0xd5010002, 0x00142902    ; 0aba4: v_cndmask_b32_e64 v2, v2, s20, s5
    dd 0x8c7e137e    ; 0abac: s_or_b32 exec_lo, exec_lo, s19
    dd 0x81148114    ; 0abb0: s_add_co_i32 s20, s20, 1
    dd 0x7e220313    ; 0abb4: v_mov_b32_e32 v17, v19
    dd 0xbf076114    ; 0abb8: s_cmp_lg_u32 s20, s97
    dd 0xbfa10546    ; 0abbc: s_cbranch_scc0 1350
    dd 0xbf870001    ; 0abc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a2262    ; 0abc4: v_cmp_ne_u32_e32 vcc_lo, s98, v17
    dd 0x4a2422c1    ; 0abc8: v_add_nc_u32_e32 v18, -1, v17
    dd 0x84828214    ; 0abcc: s_lshl_b64 s[2:3], s[20:21], 2
    dd 0x7e260262    ; 0abd0: v_mov_b32_e32 v19, s98
    dd 0xbf88ff83    ; 0abd4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50281c02    ; 0abd8: v_add_nc_u64_e32 v[20:21], s[2:3], v[14:15]
    dd 0xa9820254    ; 0abdc: s_add_nc_u64 s[2:3], s[84:85], s[2:3]
    dd 0xd44a0001, 0x02022481    ; 0abe0: v_cmp_eq_u32_e64 s1, 1, v18
    dd 0xbf887f9f    ; 0abe8: s_wait_alu depctr_va_vdst(7)
    dd 0xee050002, 0x00000016, 0x00000010    ; 0abec: global_load_b32 v22, v16, s[2:3]
    dd 0xbfc50000    ; 0abf8: s_wait_xcnt 0x0
    dd 0xd44a0002, 0x02022482    ; 0abfc: v_cmp_eq_u32_e64 s2, 2, v18
    dd 0xd44a0003, 0x02022483    ; 0ac04: v_cmp_eq_u32_e64 s3, 3, v18
    dd 0xbf883f9f    ; 0ac0c: s_wait_alu depctr_va_vdst(3)
    dd 0xee05007c, 0x00000014, 0x00000014    ; 0ac10: global_load_b32 v20, v[20:21], off
    dd 0xd44a0004, 0x02022484    ; 0ac1c: v_cmp_eq_u32_e64 s4, 4, v18
    dd 0xd44a0005, 0x02022485    ; 0ac24: v_cmp_eq_u32_e64 s5, 5, v18
    dd 0xd5010012, 0x00061308    ; 0ac2c: v_cndmask_b32_e64 v18, v8, v9, s1
    dd 0xbf870091    ; 0ac34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x000a1512    ; 0ac38: v_cndmask_b32_e64 v18, v18, v10, s2
    dd 0xd5010012, 0x000e1712    ; 0ac40: v_cndmask_b32_e64 v18, v18, v11, s3
    dd 0xbf8700a1    ; 0ac48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x00121912    ; 0ac4c: v_cndmask_b32_e64 v18, v18, v12, s4
    dd 0xbfc00000    ; 0ac54: s_wait_loadcnt 0x0
    dd 0xcf244112, 0x050d0114, 0x12001615    ; 0ac58: v_dual_cndmask_b32 v21, v18, v13, s5 :: v_dual_add_f32 v18, v20, v22
    dd 0xbf8704a1    ; 0ac64: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140001, 0x02022b12    ; 0ac68: v_cmp_gt_f32_e64 s1, v18, v21
    dd 0x8c01016a    ; 0ac70: s_or_b32 s1, vcc_lo, s1
    dd 0xbe932001    ; 0ac74: s_and_saveexec_b32 s19, s1
    dd 0xbfa5ffcc    ; 0ac78: s_cbranch_execz 65484
    dd 0x7c882262    ; 0ac7c: v_cmp_gt_i32_e32 vcc_lo, s98, v17
    dd 0xd4430001, 0x02022262    ; 0ac80: v_cmp_le_i32_e64 s1, s98, v17
    dd 0xbf870091    ; 0ac88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5227c13, 0x00062280    ; 0ac8c: v_subrev_co_ci_u32_e64 v19, null, 0, v17, s1
    dd 0xd4410001, 0x02022680    ; 0ac94: v_cmp_lt_i32_e64 s1, 0, v19
    dd 0xbf88ff83    ; 0ac9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a2826c1    ; 0aca0: v_add_nc_u32_e32 v20, -1, v19
    dd 0xbf870001    ; 0aca4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd44a0002, 0x02022881    ; 0aca8: v_cmp_eq_u32_e64 s2, 1, v20
    dd 0xd44a0003, 0x02022882    ; 0acb0: v_cmp_eq_u32_e64 s3, 2, v20
    dd 0xd44a0004, 0x02022883    ; 0acb8: v_cmp_eq_u32_e64 s4, 3, v20
    dd 0xd44a0005, 0x02022884    ; 0acc0: v_cmp_eq_u32_e64 s5, 4, v20
    dd 0xd44a0006, 0x02022885    ; 0acc8: v_cmp_eq_u32_e64 s6, 5, v20
    dd 0xd5010014, 0x000a1308    ; 0acd0: v_cndmask_b32_e64 v20, v8, v9, s2
    dd 0xbf870091    ; 0acd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x000e1514    ; 0acdc: v_cndmask_b32_e64 v20, v20, v10, s3
    dd 0xd5010014, 0x00121714    ; 0ace4: v_cndmask_b32_e64 v20, v20, v11, s4
    dd 0xbf870091    ; 0acec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00161914    ; 0acf0: v_cndmask_b32_e64 v20, v20, v12, s5
    dd 0xd5010014, 0x001a1b14    ; 0acf8: v_cndmask_b32_e64 v20, v20, v13, s6
    dd 0xbf8704a1    ; 0ad00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140002, 0x02022912    ; 0ad04: v_cmp_gt_f32_e64 s2, v18, v20
    dd 0x8b010201    ; 0ad0c: s_and_b32 s1, s1, s2
    dd 0xbe962001    ; 0ad10: s_and_saveexec_b32 s22, s1
    dd 0xbfa5ff80    ; 0ad14: s_cbranch_execz 65408
    dd 0xbe970080    ; 0ad18: s_mov_b32 s23, 0
    dd 0x7e280313    ; 0ad1c: v_mov_b32_e32 v20, v19
    dd 0xbf870001    ; 0ad20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a2628c1    ; 0ad24: v_add_nc_u32_e32 v19, -1, v20
    dd 0xd44a0001, 0x02022885    ; 0ad28: v_cmp_eq_u32_e64 s1, 5, v20
    dd 0xd44a0002, 0x02022884    ; 0ad30: v_cmp_eq_u32_e64 s2, 4, v20
    dd 0xd44a0003, 0x02022883    ; 0ad38: v_cmp_eq_u32_e64 s3, 3, v20
    dd 0xd44a0004, 0x02022882    ; 0ad40: v_cmp_eq_u32_e64 s4, 2, v20
    dd 0xd44a0005, 0x02022881    ; 0ad48: v_cmp_eq_u32_e64 s5, 1, v20
    dd 0xd44a0006, 0x02022880    ; 0ad50: v_cmp_eq_u32_e64 s6, 0, v20
    dd 0xd44c0007, 0x02022882    ; 0ad58: v_cmp_gt_u32_e64 s7, 2, v20
    dd 0x4a2828c2    ; 0ad60: v_add_nc_u32_e32 v20, -2, v20
    dd 0xd44a0008, 0x02022681    ; 0ad64: v_cmp_eq_u32_e64 s8, 1, v19
    dd 0xd44a0009, 0x02022682    ; 0ad6c: v_cmp_eq_u32_e64 s9, 2, v19
    dd 0xd44a000a, 0x02022683    ; 0ad74: v_cmp_eq_u32_e64 s10, 3, v19
    dd 0xd44a000b, 0x02022684    ; 0ad7c: v_cmp_eq_u32_e64 s11, 4, v19
    dd 0xd44a000c, 0x02022685    ; 0ad84: v_cmp_eq_u32_e64 s12, 5, v19
    dd 0xd44a000d, 0x02022881    ; 0ad8c: v_cmp_eq_u32_e64 s13, 1, v20
    dd 0xd44a000e, 0x02022882    ; 0ad94: v_cmp_eq_u32_e64 s14, 2, v20
    dd 0xd44a000f, 0x02022883    ; 0ad9c: v_cmp_eq_u32_e64 s15, 3, v20
    dd 0xd44a0010, 0x02022884    ; 0ada4: v_cmp_eq_u32_e64 s16, 4, v20
    dd 0xd44a0011, 0x02022885    ; 0adac: v_cmp_eq_u32_e64 s17, 5, v20
    dd 0xcf249108, 0x08090102, 0x15080314    ; 0adb4: v_dual_cndmask_b32 v20, v8, v9, s8 :: v_dual_cndmask_b32 v21, v2, v3, s8
    dd 0xbf870091    ; 0adc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x090a0115, 0x15090414    ; 0adc4: v_dual_cndmask_b32 v20, v20, v10, s9 :: v_dual_cndmask_b32 v21, v21, v4, s9
    dd 0xcf249114, 0x0a0b0115, 0x150a0514    ; 0add0: v_dual_cndmask_b32 v20, v20, v11, s10 :: v_dual_cndmask_b32 v21, v21, v5, s10
    dd 0xbf870091    ; 0addc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x0b0c0115, 0x150b0614    ; 0ade0: v_dual_cndmask_b32 v20, v20, v12, s11 :: v_dual_cndmask_b32 v21, v21, v6, s11
    dd 0xcf249114, 0x0c0d0115, 0x150c0714    ; 0adec: v_dual_cndmask_b32 v20, v20, v13, s12 :: v_dual_cndmask_b32 v21, v21, v7, s12
    dd 0xbf870231    ; 0adf8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf24910d, 0x0114010c, 0x0c02140d    ; 0adfc: v_dual_cndmask_b32 v13, v13, v20, s1 :: v_dual_cndmask_b32 v12, v12, v20, s2
    dd 0xcf24910b, 0x0314010a, 0x0a04140b    ; 0ae08: v_dual_cndmask_b32 v11, v11, v20, s3 :: v_dual_cndmask_b32 v10, v10, v20, s4
    dd 0xcf249109, 0x05140108, 0x08061409    ; 0ae14: v_dual_cndmask_b32 v9, v9, v20, s5 :: v_dual_cndmask_b32 v8, v8, v20, s6
    dd 0xcf249107, 0x01150106, 0x06021507    ; 0ae20: v_dual_cndmask_b32 v7, v7, v21, s1 :: v_dual_cndmask_b32 v6, v6, v21, s2
    dd 0xcf249105, 0x03150104, 0x04041505    ; 0ae2c: v_dual_cndmask_b32 v5, v5, v21, s3 :: v_dual_cndmask_b32 v4, v4, v21, s4
    dd 0xcf249103, 0x05150102, 0x02061503    ; 0ae38: v_dual_cndmask_b32 v3, v3, v21, s5 :: v_dual_cndmask_b32 v2, v2, v21, s6
    dd 0xbf870094    ; 0ae44: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00361308    ; 0ae48: v_cndmask_b32_e64 v20, v8, v9, s13
    dd 0xd5010014, 0x003a1514    ; 0ae50: v_cndmask_b32_e64 v20, v20, v10, s14
    dd 0xbf870091    ; 0ae58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x003e1714    ; 0ae5c: v_cndmask_b32_e64 v20, v20, v11, s15
    dd 0xd5010014, 0x00421914    ; 0ae64: v_cndmask_b32_e64 v20, v20, v12, s16
    dd 0xbf870091    ; 0ae6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00461b14    ; 0ae70: v_cndmask_b32_e64 v20, v20, v13, s17
    dd 0xd41b0001, 0x02022912    ; 0ae78: v_cmp_ngt_f32_e64 s1, v18, v20
    dd 0x8c010107    ; 0ae80: s_or_b32 s1, s7, s1
    dd 0xbf870499    ; 0ae84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b01017e    ; 0ae88: s_and_b32 s1, exec_lo, s1
    dd 0x8c171701    ; 0ae8c: s_or_b32 s23, s1, s23
    dd 0xbf870009    ; 0ae90: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e177e    ; 0ae94: s_and_not1_b32 exec_lo, exec_lo, s23
    dd 0xbfa6ffa0    ; 0ae98: s_cbranch_execnz 65440
    dd 0x8c7e177e    ; 0ae9c: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfa0ff1d    ; 0aea0: s_branch 65309
    dd 0xbe832000    ; 0aea4: s_and_saveexec_b32 s3, s0
    dd 0xbfa50020    ; 0aea8: s_cbranch_execz 32
    dd 0xbf88ff83    ; 0aeac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 0aeb0: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe86007e    ; 0aeb8: s_mov_b32 s6, exec_lo
    dd 0xbe85007e    ; 0aebc: s_mov_b32 s5, exec_lo
    dd 0xbf870001    ; 0aec0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0aec4: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 0aec8: s_cbranch_execz 8
    dd 0x7e040280    ; 0aecc: v_mov_b32_e32 v2, 0
    dd 0xbe861806    ; 0aed0: s_bcnt1_i32_b32 s6, s6
    dd 0xbf870009    ; 0aed4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060206    ; 0aed8: v_mov_b32_e32 v3, s6
    dd 0xbf880f9f    ; 0aedc: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d4058, 0x01980002, 0x00000002    ; 0aee0: global_atomic_add_u32 v2, v2, v3, s[88:89] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 0aeec: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 0aef0: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc00000    ; 0aef4: s_wait_loadcnt 0x0
    dd 0x7e0a0502    ; 0aef8: v_readfirstlane_b32 s5, v2
    dd 0xbf88ff83    ; 0aefc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 0af00: v_mov_b32_e32 v2, 0x4b400
    dd 0x8106c102    ; 0af08: s_add_co_i32 s6, s2, -1
    dd 0x4a020205    ; 0af0c: v_add_nc_u32_e32 v1, s5, v1
    dd 0xbf870001    ; 0af10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940206    ; 0af14: v_cmp_eq_u32_e32 vcc_lo, s6, v1
    dd 0xd5010001, 0x01a90280    ; 0af18: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 0af20: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 0af24: ds_store_b32 v2, v1
    dd 0x8c7e037e    ; 0af2c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc90000    ; 0af30: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 0af34: s_barrier_signal -1
    dd 0xbf88ff83    ; 0af38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202ff, 0x0004b400    ; 0af3c: v_mov_b32_e32 v1, 0x4b400
    dd 0xbf94ffff    ; 0af44: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0af48: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x01000001    ; 0af4c: ds_load_b32 v1, v1
    dd 0xbfc60000    ; 0af54: s_wait_dscnt 0x0
    dd 0x7c940280    ; 0af58: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbfa3f872    ; 0af5c: s_cbranch_vccz 63602
    dd 0xbfa006b7    ; 0af60: s_branch 1719
    dd 0xbe820080    ; 0af64: s_mov_b32 s2, 0
    dd 0xbe832000    ; 0af68: s_and_saveexec_b32 s3, s0
    dd 0xbfa5057d    ; 0af6c: s_cbranch_execz 1405
    dd 0xbf88ff83    ; 0af70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 0af74: v_mov_b32_e32 v1, 0
    dd 0xbf048161    ; 0af78: s_cmp_lt_i32 s97, 1
    dd 0xbfa20012    ; 0af7c: s_cbranch_scc1 18
    dd 0xbe8400ff, 0x00013700    ; 0af80: s_mov_b32 s4, 0x13700
    dd 0xbe850061    ; 0af88: s_mov_b32 s5, s97
    dd 0xbf870009    ; 0af8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8105c105    ; 0af90: s_add_co_i32 s5, s5, -1
    dd 0xbfc00000    ; 0af94: s_wait_loadcnt 0x0
    dd 0x7e040204    ; 0af98: v_mov_b32_e32 v2, s4
    dd 0x81048204    ; 0af9c: s_add_co_i32 s4, s4, 2
    dd 0xbf068005    ; 0afa0: s_cmp_eq_u32 s5, 0
    dd 0xbf880f9f    ; 0afa4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000002    ; 0afa8: ds_load_u16 v3, v2
    dd 0xd87c0300, 0x00000102    ; 0afb0: ds_store_b16 v2, v1 offset:768
    dd 0xbfc60001    ; 0afb8: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0afbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a020701    ; 0afc0: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbfa1fff1    ; 0afc4: s_cbranch_scc0 65521
    dd 0x8b077e0c    ; 0afc8: s_and_b32 s7, s12, exec_lo
    dd 0x8c7e037e    ; 0afcc: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0fd01    ; 0afd0: s_branch 64769
    dd 0x8b6a037e    ; 0afd4: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa40691    ; 0afd8: s_cbranch_vccnz 1681
    dd 0xbf04ff1c, 0x00000101    ; 0afdc: s_cmp_lt_i32 s28, 0x101
    dd 0x960d6062    ; 0afe4: s_mul_i32 s13, s98, s96
    dd 0x96066121    ; 0afe8: s_mul_i32 s6, s33, s97
    dd 0xbe870080    ; 0afec: s_mov_b32 s7, 0
    dd 0xbe816562    ; 0aff0: s_cvt_f32_u32 s1, s98
    dd 0x980c80c1    ; 0aff4: s_cselect_b32 s12, -1, 0
    dd 0xbf0aff02, 0x000001c9    ; 0aff8: s_cmp_lt_u32 s2, 0x1c9
    dd 0xbf870009    ; 0b000: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6840001, 0x02010001    ; 0b004: v_s_rcp_f32 s1, s1
    dd 0x980e80c1    ; 0b00c: s_cselect_b32 s14, -1, 0
    dd 0xbf04ff0d, 0x00000601    ; 0b010: s_cmp_lt_i32 s13, 0x601
    dd 0x980f80c1    ; 0b018: s_cselect_b32 s15, -1, 0
    dd 0x84828206    ; 0b01c: s_lshl_b64 s[2:3], s[6:7], 2
    dd 0x8106ff62, 0x0001ffff    ; 0b020: s_add_co_i32 s6, s98, 0x1ffff
    dd 0x81876280    ; 0b028: s_sub_co_i32 s7, 0, s98
    dd 0x8b0c0f0c    ; 0b02c: s_and_b32 s12, s12, s15
    dd 0xa98a020a    ; 0b030: s_add_nc_u64 s[10:11], s[10:11], s[2:3]
    dd 0x8b0e0e0c    ; 0b034: s_and_b32 s14, s12, s14
    dd 0xa201ff01, 0x4f7ffffe    ; 0b038: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf87059b    ; 0b040: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe816701    ; 0b044: s_cvt_u32_f32 s1, s1
    dd 0x96070107    ; 0b048: s_mul_i32 s7, s7, s1
    dd 0xbf870499    ; 0b04c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870701    ; 0b050: s_mul_hi_u32 s7, s1, s7
    dd 0x81010701    ; 0b054: s_add_co_i32 s1, s1, s7
    dd 0xbf870499    ; 0b058: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96810106    ; 0b05c: s_mul_hi_u32 s1, s6, s1
    dd 0x96076201    ; 0b060: s_mul_i32 s7, s1, s98
    dd 0x810c8101    ; 0b064: s_add_co_i32 s12, s1, 1
    dd 0x81860706    ; 0b068: s_sub_co_i32 s6, s6, s7
    dd 0xbf870009    ; 0b06c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81876206    ; 0b070: s_sub_co_i32 s7, s6, s98
    dd 0xbf096206    ; 0b074: s_cmp_ge_u32 s6, s98
    dd 0x9801010c    ; 0b078: s_cselect_b32 s1, s12, s1
    dd 0x98060607    ; 0b07c: s_cselect_b32 s6, s7, s6
    dd 0x81078101    ; 0b080: s_add_co_i32 s7, s1, 1
    dd 0xbf096206    ; 0b084: s_cmp_ge_u32 s6, s98
    dd 0x980c0107    ; 0b088: s_cselect_b32 s12, s7, s1
    dd 0x8b017e0e    ; 0b08c: s_and_b32 s1, s14, exec_lo
    dd 0xbfa10538    ; 0b090: s_cbranch_scc0 1336
    dd 0xbf04810d    ; 0b094: s_cmp_lt_i32 s13, 1
    dd 0xbfa205fa    ; 0b098: s_cbranch_scc1 1530
    dd 0xbf88ff83    ; 0b09c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0001, 0x0202000c    ; 0b0a0: v_mul_lo_u32 v1, s12, v0
    dd 0x30040082    ; 0b0a8: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xa9820256    ; 0b0ac: s_add_nc_u64 s[2:3], s[86:87], s[2:3]
    dd 0x7e060280    ; 0b0b0: v_mov_b32_e32 v3, 0
    dd 0x84068a0c    ; 0b0b4: s_lshl_b32 s6, s12, 10
    dd 0x381000ff, 0x00000300    ; 0b0b8: v_or_b32_e32 v8, 0x300, v0
    dd 0xbe870080    ; 0b0c0: s_mov_b32 s7, 0
    dd 0x381200ff, 0x00000200    ; 0b0c4: v_or_b32_e32 v9, 0x200, v0
    dd 0x5008045a    ; 0b0cc: v_add_nc_u64_e32 v[4:5], s[90:91], v[2:3]
    dd 0x500c045c    ; 0b0d0: v_add_nc_u64_e32 v[6:7], s[92:93], v[2:3]
    dd 0xd72c000a, 0x0202100c    ; 0b0d4: v_mul_lo_u32 v10, s12, v8
    dd 0xbe8e0080    ; 0b0dc: s_mov_b32 s14, 0
    dd 0xd72c000b, 0x0202120c    ; 0b0e0: v_mul_lo_u32 v11, s12, v9
    dd 0x381a00ff, 0x00000100    ; 0b0e8: v_or_b32_e32 v13, 0x100, v0
    dd 0xa9820802    ; 0b0f0: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x7e180302    ; 0b0f4: v_mov_b32_e32 v12, v2
    dd 0x50100402    ; 0b0f8: v_add_nc_u64_e32 v[8:9], s[2:3], v[2:3]
    dd 0xbf870003    ; 0b0fc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd72c000d, 0x02021a0c    ; 0b100: v_mul_lo_u32 v13, s12, v13
    dd 0xbfa0000d    ; 0b108: s_branch 13
    dd 0x8c7e017e    ; 0b10c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x500808ff, 0x00001000    ; 0b110: v_add_nc_u64_e32 v[4:5], 0x1000, v[4:5]
    dd 0x500c0cff, 0x00001000    ; 0b118: v_add_nc_u64_e32 v[6:7], 0x1000, v[6:7]
    dd 0x501010ff, 0x00001000    ; 0b120: v_add_nc_u64_e32 v[8:9], 0x1000, v[8:9]
    dd 0xb78e0400    ; 0b128: s_addk_co_i32 s14, 0x400
    dd 0x81070607    ; 0b12c: s_add_co_i32 s7, s7, s6
    dd 0x4a1818ff, 0x00001000    ; 0b130: v_add_nc_u32_e32 v12, 0x1000, v12
    dd 0xbf040d0e    ; 0b138: s_cmp_lt_i32 s14, s13
    dd 0xbfa105d1    ; 0b13c: s_cbranch_scc0 1489
    dd 0xbf88ff83    ; 0b140: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a32000e    ; 0b144: v_add_nc_u32_e32 v25, s14, v0
    dd 0xbf8701c1    ; 0b148: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd4440003, 0x0202320d    ; 0b14c: v_cmp_gt_i32_e64 s3, s13, v25
    dd 0x4a2832ff, 0x00000100    ; 0b154: v_add_nc_u32_e32 v20, 0x100, v25
    dd 0x4a1e32ff, 0x00000200    ; 0b15c: v_add_nc_u32_e32 v15, 0x200, v25
    dd 0x4a1c32ff, 0x00000300    ; 0b164: v_add_nc_u32_e32 v14, 0x300, v25
    dd 0xd4440002, 0x0202280d    ; 0b16c: v_cmp_gt_i32_e64 s2, s13, v20
    dd 0xbf870193    ; 0b174: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4440001, 0x02021e0d    ; 0b178: v_cmp_gt_i32_e64 s1, s13, v15
    dd 0x7c881c0d    ; 0b180: v_cmp_gt_i32_e32 vcc_lo, s13, v14
    dd 0xbfc00002    ; 0b184: s_wait_loadcnt 0x2
    dd 0xbf8700a3    ; 0b188: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000a2880    ; 0b18c: v_cndmask_b32_e64 v2, 0, v20, s2
    dd 0xbfc00000    ; 0b194: s_wait_loadcnt 0x0
    dd 0x3e200482    ; 0b198: v_lshlrev_b64_e32 v[16:17], 2, v[2:3]
    dd 0xd5010002, 0x00061e80    ; 0b19c: v_cndmask_b32_e64 v2, 0, v15, s1
    dd 0xbf870191    ; 0b1a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e240482    ; 0b1a8: v_lshlrev_b64_e32 v[18:19], 2, v[2:3]
    dd 0x5034205a    ; 0b1ac: v_add_nc_u64_e32 v[26:27], s[90:91], v[16:17]
    dd 0xbfc60002    ; 0b1b0: s_wait_dscnt 0x2
    dd 0x5038200a    ; 0b1b4: v_add_nc_u64_e32 v[28:29], s[10:11], v[16:17]
    dd 0x5020205c    ; 0b1b8: v_add_nc_u64_e32 v[16:17], s[92:93], v[16:17]
    dd 0x02041c80    ; 0b1bc: v_cndmask_b32_e32 v2, 0, v14, vcc_lo
    dd 0x503c245a    ; 0b1c0: v_add_nc_u64_e32 v[30:31], s[90:91], v[18:19]
    dd 0x5040240a    ; 0b1c4: v_add_nc_u64_e32 v[32:33], s[10:11], v[18:19]
    dd 0x5044245c    ; 0b1c8: v_add_nc_u64_e32 v[34:35], s[92:93], v[18:19]
    dd 0xbf870004    ; 0b1cc: s_delay_alu instid0(VALU_DEP_4)
    dd 0x3e480482    ; 0b1d0: v_lshlrev_b64_e32 v[36:37], 2, v[2:3]
    dd 0xbf880f9f    ; 0b1d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000016, 0x0000001a    ; 0b1d8: global_load_b32 v22, v[26:27], off
    dd 0xee05007c, 0x00000017, 0x0000001c    ; 0b1e4: global_load_b32 v23, v[28:29], off
    dd 0xee05007c, 0x00000018, 0x00000010    ; 0b1f0: global_load_b32 v24, v[16:17], off
    dd 0xee05007c, 0x00000012, 0x0000001e    ; 0b1fc: global_load_b32 v18, v[30:31], off
    dd 0xee05007c, 0x00000013, 0x00000020    ; 0b208: global_load_b32 v19, v[32:33], off
    dd 0xbfc50004    ; 0b214: s_wait_xcnt 0x4
    dd 0xbf88ff93    ; 0b218: s_wait_alu depctr_vm_vsrc(4)
    dd 0x5034485a    ; 0b21c: v_add_nc_u64_e32 v[26:27], s[90:91], v[36:37]
    dd 0xbfc50003    ; 0b220: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 0b224: s_wait_alu depctr_vm_vsrc(3)
    dd 0x5038480a    ; 0b228: v_add_nc_u64_e32 v[28:29], s[10:11], v[36:37]
    dd 0xbfc50001    ; 0b22c: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 0b230: s_wait_alu depctr_vm_vsrc(1)
    dd 0x503c485c    ; 0b234: v_add_nc_u64_e32 v[30:31], s[92:93], v[36:37]
    dd 0xee05007c, 0x00000015, 0x00000022    ; 0b238: global_load_b32 v21, v[34:35], off
    dd 0xbf882f9f    ; 0b244: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000002, 0x0000001a    ; 0b248: global_load_b32 v2, v[26:27], off
    dd 0xbf881f9f    ; 0b254: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000010, 0x0000001c    ; 0b258: global_load_b32 v16, v[28:29], off
    dd 0xbf880f9f    ; 0b264: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000011, 0x0000001e    ; 0b268: global_load_b32 v17, v[30:31], off
    dd 0xbfc50000    ; 0b274: s_wait_xcnt 0x0
    dd 0xbe882003    ; 0b278: s_and_saveexec_b32 s8, s3
    dd 0xbfa5004b    ; 0b27c: s_cbranch_execz 75
    dd 0xbf88ff8b    ; 0b280: s_wait_alu depctr_vm_vsrc(2)
    dd 0xee05007c, 0x0000001a, 0x00000004    ; 0b284: global_load_b32 v26, v[4:5], off
    dd 0xee05007c, 0x0000001b, 0x00000006    ; 0b290: global_load_b32 v27, v[6:7], off
    dd 0xbf88ff8f    ; 0b29c: s_wait_alu depctr_vm_vsrc(3)
    dd 0xee05007c, 0x0000001d, 0x00000008    ; 0b2a0: global_load_b32 v29, v[8:9], off
    dd 0x4a380207    ; 0b2ac: v_add_nc_u32_e32 v28, s7, v1
    dd 0xbfc00002    ; 0b2b0: s_wait_loadcnt 0x2
    dd 0xbf88ff8f    ; 0b2b4: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870091    ; 0b2b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf551095, 0x001c0081, 0x1e001a1c    ; 0b2bc: v_dual_lshrrev_b32 v28, 21, v28 :: v_dual_lshlrev_b32 v30, 1, v26
    dd 0xd60b001c, 0x0479ff1c, 0x00000300    ; 0b2c8: v_mad_u32_u24 v28, v28, 0x300, v30
    dd 0x4a3c3cff, 0x00013400    ; 0b2d4: v_add_nc_u32_e32 v30, 0x13400, v30
    dd 0xbf881f9f    ; 0b2dc: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x1f00001c    ; 0b2e0: ds_load_u16 v31, v28 offset:29696
    dd 0xbf880f9f    ; 0b2e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00600, 0x2000001e    ; 0b2ec: ds_load_u16 v32, v30 offset:1536
    dd 0xbf88ff83    ; 0b2f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x1c00001e    ; 0b2f8: ds_load_u16 v28, v30
    dd 0xbfc00001    ; 0b300: s_wait_loadcnt 0x1
    dd 0xd834e420, 0x00001b0c    ; 0b304: ds_store_b32 v12, v27 offset:58400
    dd 0xbfc80003    ; 0b30c: s_wait_loadcnt_dscnt 0x3
    dd 0xbf88ff83    ; 0b310: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a363f1d    ; 0b314: v_add_nc_u32_e32 v27, v29, v31
    dd 0xbf8700a1    ; 0b318: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x001b008f, 0x21401b1d    ; 0b31c: v_dual_lshrrev_b32 v29, 4, v27 :: v_dual_bitop2_b32 v33, 15, v27 bitop3:0x40
    dd 0xbfc60002    ; 0b328: s_wait_dscnt 0x2
    dd 0x4a3c411d    ; 0b32c: v_add_nc_u32_e32 v30, v29, v32
    dd 0xbf870112    ; 0b330: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0003, 0x02024280    ; 0b334: v_cmp_eq_u32_e64 s3, 0, v33
    dd 0x303e3c85    ; 0b33c: v_lshlrev_b32_e32 v31, 5, v30
    dd 0xbf870001    ; 0b340: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560020, 0x047d0321    ; 0b344: v_lshl_or_b32 v32, v33, 1, v31
    dd 0xbf880f9f    ; 0b34c: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00001920    ; 0b350: ds_store_b16 v32, v25 offset:41984
    dd 0xbfc50000    ; 0b358: s_wait_xcnt 0x0
    dd 0x8b7e037e    ; 0b35c: s_and_b32 exec_lo, exec_lo, s3
    dd 0xbfa50012    ; 0b360: s_cbranch_execz 18
    dd 0xbf88ff83    ; 0b364: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350019, 0x047dff1e, 0xffffffe4    ; 0b368: v_mad_u32 v25, v30, 0xffffffe4, v31
    dd 0xbfc60002    ; 0b374: s_wait_dscnt 0x2
    dd 0x7e38d71c    ; 0b378: v_cvt_u32_u16_e32 v28, v28.l
    dd 0xbf870091    ; 0b37c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x001d011c, 0x1b001b1d    ; 0b380: v_dual_lshlrev_b32 v29, 12, v29 :: v_dual_sub_nc_u32 v27, v28, v27
    dd 0x26363690    ; 0b38c: v_min_u32_e32 v27, 16, v27
    dd 0xbf870091    ; 0b390: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30363698    ; 0b394: v_lshlrev_b32_e32 v27, 24, v27
    dd 0xd658001a, 0x046a371d    ; 0b398: v_or3_b32 v26, v29, v27, v26
    dd 0xbf880f9f    ; 0b3a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001a19    ; 0b3a4: ds_store_b32 v25, v26 offset:56576
    dd 0x8c7e087e    ; 0b3ac: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe832002    ; 0b3b0: s_and_saveexec_b32 s3, s2
    dd 0xbfa5003f    ; 0b3b4: s_cbranch_execz 63
    dd 0xbfc00008    ; 0b3b8: s_wait_loadcnt 0x8
    dd 0xbf88ff83    ; 0b3bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000d0081, 0x1a001619    ; 0b3c0: v_dual_add_nc_u32 v25, s7, v13 :: v_dual_lshlrev_b32 v26, 1, v22
    dd 0xbe8200ff, 0x00013400    ; 0b3cc: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0b3d4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00190002, 0x1b001a19    ; 0b3d8: v_dual_lshrrev_b32 v25, 21, v25 :: v_dual_add_nc_u32 v27, s2, v26
    dd 0xbf870001    ; 0b3e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b001a, 0x0469ff19, 0x00000300    ; 0b3e8: v_mad_u32_u24 v26, v25, 0x300, v26
    dd 0xbf880f9f    ; 0b3f4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x1900001b    ; 0b3f8: ds_load_u16 v25, v27
    dd 0xbf88ff83    ; 0b400: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x1b00001b    ; 0b404: ds_load_u16 v27, v27 offset:1536
    dd 0xd8f07400, 0x1a00001a    ; 0b40c: ds_load_u16 v26, v26 offset:29696
    dd 0xbfc00006    ; 0b414: s_wait_loadcnt 0x6
    dd 0xd834e820, 0x0000180c    ; 0b418: ds_store_b32 v12, v24 offset:59424
    dd 0xbfc60001    ; 0b420: s_wait_dscnt 0x1
    dd 0x4a2e3517    ; 0b424: v_add_nc_u32_e32 v23, v23, v26
    dd 0xbf88ff83    ; 0b428: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b42c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0017008f, 0x1c401718    ; 0b430: v_dual_lshrrev_b32 v24, 4, v23 :: v_dual_bitop2_b32 v28, 15, v23 bitop3:0x40
    dd 0x4a343718    ; 0b43c: v_add_nc_u32_e32 v26, v24, v27
    dd 0xbf870112    ; 0b440: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0002, 0x02023880    ; 0b444: v_cmp_eq_u32_e64 s2, 0, v28
    dd 0x30363485    ; 0b44c: v_lshlrev_b32_e32 v27, 5, v26
    dd 0xbf870001    ; 0b450: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd656001c, 0x046d031c    ; 0b454: v_lshl_or_b32 v28, v28, 1, v27
    dd 0xbf880f9f    ; 0b45c: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x0000141c    ; 0b460: ds_store_b16 v28, v20 offset:41984
    dd 0x8b7e027e    ; 0b468: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50011    ; 0b46c: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0b470: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350014, 0x046dff1a, 0xffffffe4    ; 0b474: v_mad_u32 v20, v26, 0xffffffe4, v27
    dd 0x7e32d719    ; 0b480: v_cvt_u32_u16_e32 v25, v25.l
    dd 0xbf870091    ; 0b484: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00180119, 0x17001718    ; 0b488: v_dual_lshlrev_b32 v24, 12, v24 :: v_dual_sub_nc_u32 v23, v25, v23
    dd 0x262e2e90    ; 0b494: v_min_u32_e32 v23, 16, v23
    dd 0xbf870091    ; 0b498: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x302e2e98    ; 0b49c: v_lshlrev_b32_e32 v23, 24, v23
    dd 0xd6580016, 0x045a2f18    ; 0b4a0: v_or3_b32 v22, v24, v23, v22
    dd 0xbf880f9f    ; 0b4a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001614    ; 0b4ac: ds_store_b32 v20, v22 offset:56576
    dd 0x8c7e037e    ; 0b4b4: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822001    ; 0b4b8: s_and_saveexec_b32 s2, s1
    dd 0xbfa5003f    ; 0b4bc: s_cbranch_execz 63
    dd 0xbfc00005    ; 0b4c0: s_wait_loadcnt 0x5
    dd 0xbf88ff83    ; 0b4c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000b0081, 0x16001214    ; 0b4c8: v_dual_add_nc_u32 v20, s7, v11 :: v_dual_lshlrev_b32 v22, 1, v18
    dd 0xbe8100ff, 0x00013400    ; 0b4d4: s_mov_b32 s1, 0x13400
    dd 0xbf870481    ; 0b4dc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00140001, 0x17001614    ; 0b4e0: v_dual_lshrrev_b32 v20, 21, v20 :: v_dual_add_nc_u32 v23, s1, v22
    dd 0xbf870001    ; 0b4ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0016, 0x0459ff14, 0x00000300    ; 0b4f0: v_mad_u32_u24 v22, v20, 0x300, v22
    dd 0xbf880f9f    ; 0b4fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x14000017    ; 0b500: ds_load_u16 v20, v23
    dd 0xbf88ff83    ; 0b508: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x17000017    ; 0b50c: ds_load_u16 v23, v23 offset:1536
    dd 0xd8f07400, 0x16000016    ; 0b514: ds_load_u16 v22, v22 offset:29696
    dd 0xbfc00003    ; 0b51c: s_wait_loadcnt 0x3
    dd 0xd834ec20, 0x0000150c    ; 0b520: ds_store_b32 v12, v21 offset:60448
    dd 0xbfc60001    ; 0b528: s_wait_dscnt 0x1
    dd 0x4a262d13    ; 0b52c: v_add_nc_u32_e32 v19, v19, v22
    dd 0xbf88ff83    ; 0b530: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b534: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0013008f, 0x18401315    ; 0b538: v_dual_lshrrev_b32 v21, 4, v19 :: v_dual_bitop2_b32 v24, 15, v19 bitop3:0x40
    dd 0x4a2c2f15    ; 0b544: v_add_nc_u32_e32 v22, v21, v23
    dd 0xbf870112    ; 0b548: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0001, 0x02023080    ; 0b54c: v_cmp_eq_u32_e64 s1, 0, v24
    dd 0x302e2c85    ; 0b554: v_lshlrev_b32_e32 v23, 5, v22
    dd 0xbf870001    ; 0b558: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560018, 0x045d0318    ; 0b55c: v_lshl_or_b32 v24, v24, 1, v23
    dd 0xbf880f9f    ; 0b564: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000f18    ; 0b568: ds_store_b16 v24, v15 offset:41984
    dd 0x8b7e017e    ; 0b570: s_and_b32 exec_lo, exec_lo, s1
    dd 0xbfa50011    ; 0b574: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0b578: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000f, 0x045dff16, 0xffffffe4    ; 0b57c: v_mad_u32 v15, v22, 0xffffffe4, v23
    dd 0x7e28d714    ; 0b588: v_cvt_u32_u16_e32 v20, v20.l
    dd 0xbf870091    ; 0b58c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00150114, 0x13001315    ; 0b590: v_dual_lshlrev_b32 v21, 12, v21 :: v_dual_sub_nc_u32 v19, v20, v19
    dd 0x26262690    ; 0b59c: v_min_u32_e32 v19, 16, v19
    dd 0xbf870091    ; 0b5a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30262698    ; 0b5a4: v_lshlrev_b32_e32 v19, 24, v19
    dd 0xd6580012, 0x044a2715    ; 0b5a8: v_or3_b32 v18, v21, v19, v18
    dd 0xbf880f9f    ; 0b5b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000120f    ; 0b5b4: ds_store_b32 v15, v18 offset:56576
    dd 0x8c7e027e    ; 0b5bc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe81206a    ; 0b5c0: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5fed1    ; 0b5c4: s_cbranch_execz 65233
    dd 0xbf88ff83    ; 0b5c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1e1407    ; 0b5cc: v_add_nc_u32_e32 v15, s7, v10
    dd 0xbfc00002    ; 0b5d0: s_wait_loadcnt 0x2
    dd 0xbf870091    ; 0b5d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf455081, 0x00020095, 0x0f000f12    ; 0b5d8: v_dual_lshlrev_b32 v18, 1, v2 :: v_dual_lshrrev_b32 v15, 21, v15
    dd 0x4a2624ff, 0x00013400    ; 0b5e4: v_add_nc_u32_e32 v19, 0x13400, v18
    dd 0xbf870002    ; 0b5ec: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd60b0012, 0x0449ff0f, 0x00000300    ; 0b5f0: v_mad_u32_u24 v18, v15, 0x300, v18
    dd 0xbf880f9f    ; 0b5fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x0f000013    ; 0b600: ds_load_u16 v15, v19
    dd 0xbf88ff83    ; 0b608: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x13000013    ; 0b60c: ds_load_u16 v19, v19 offset:1536
    dd 0xd8f07400, 0x12000012    ; 0b614: ds_load_u16 v18, v18 offset:29696
    dd 0xbfc00000    ; 0b61c: s_wait_loadcnt 0x0
    dd 0xd834f020, 0x0000110c    ; 0b620: ds_store_b32 v12, v17 offset:61472
    dd 0xbfc60001    ; 0b628: s_wait_dscnt 0x1
    dd 0x4a202510    ; 0b62c: v_add_nc_u32_e32 v16, v16, v18
    dd 0xbf88ff83    ; 0b630: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0b634: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0010008f, 0x14401011    ; 0b638: v_dual_lshrrev_b32 v17, 4, v16 :: v_dual_bitop2_b32 v20, 15, v16 bitop3:0x40
    dd 0x4a242711    ; 0b644: v_add_nc_u32_e32 v18, v17, v19
    dd 0xbf870112    ; 0b648: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c942880    ; 0b64c: v_cmp_eq_u32_e32 vcc_lo, 0, v20
    dd 0x30262485    ; 0b650: v_lshlrev_b32_e32 v19, 5, v18
    dd 0xbf870001    ; 0b654: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560014, 0x044d0314    ; 0b658: v_lshl_or_b32 v20, v20, 1, v19
    dd 0xbf880f9f    ; 0b660: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000e14    ; 0b664: ds_store_b16 v20, v14 offset:41984
    dd 0x8b7e6a7e    ; 0b66c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5fea6    ; 0b670: s_cbranch_execz 65190
    dd 0xbf88ff83    ; 0b674: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000e, 0x044dff12, 0xffffffe4    ; 0b678: v_mad_u32 v14, v18, 0xffffffe4, v19
    dd 0x7e1ed70f    ; 0b684: v_cvt_u32_u16_e32 v15, v15.l
    dd 0xbf870091    ; 0b688: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x0011010f, 0x0f001011    ; 0b68c: v_dual_lshlrev_b32 v17, 12, v17 :: v_dual_sub_nc_u32 v15, v15, v16
    dd 0x261e1e90    ; 0b698: v_min_u32_e32 v15, 16, v15
    dd 0xbf870091    ; 0b69c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x301e1e98    ; 0b6a0: v_lshlrev_b32_e32 v15, 24, v15
    dd 0xd6580002, 0x040a1f11    ; 0b6a4: v_or3_b32 v2, v17, v15, v2
    dd 0xbf880f9f    ; 0b6ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000020e    ; 0b6b0: ds_store_b32 v14, v2 offset:56576
    dd 0xbfa0fe94    ; 0b6b8: s_branch 65172
    dd 0xbe890080    ; 0b6bc: s_mov_b32 s9, 0
    dd 0xbe980080    ; 0b6c0: s_mov_b32 s24, 0
    dd 0xbe8a007e    ; 0b6c4: s_mov_b32 s10, exec_lo
    dd 0x7d886639    ; 0b6c8: v_cmpx_gt_i32_e32 s57, v51
    dd 0xbfa503a7    ; 0b6cc: s_cbranch_execz 935
    dd 0xbf88ff83    ; 0b6d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0002, 0x0200c30c    ; 0b6d4: v_mad_nc_u64_u32 v[2:3], v12, s97, 0
    dd 0xca220080, 0x05046a82    ; 0b6dc: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v53
    dd 0xd4440001, 0x02026839    ; 0b6e4: v_cmp_gt_i32_e64 s1, s57, v52
    dd 0xcf59209f, 0x000c00c0, 0x0d143506    ; 0b6ec: v_dual_ashrrev_i32 v6, 31, v12 :: v_dual_bitop2_b32 v13, 64, v53 bitop3:0x14
    dd 0xbf882f9f    ; 0b6f8: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c054, 0x0000000e, 0x00000004    ; 0b6fc: global_load_b128 v[14:17], v4, s[84:85]
    dd 0xbfc50000    ; 0b708: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b70c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080856    ; 0b710: v_add_nc_u64_e32 v[4:5], s[86:87], v[4:5]
    dd 0xd5010007, 0x00066880    ; 0b714: v_cndmask_b32_e64 v7, 0, v52, s1
    dd 0xd6350003, 0x040cc306    ; 0b71c: v_mad_u32 v3, v6, s97, v3
    dd 0xbf870112    ; 0b724: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0c0e1a    ; 0b728: v_add_nc_u32_e32 v6, s26, v7
    dd 0xd6520002, 0x04110502    ; 0b72c: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870002    ; 0b734: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000a, 0x0200c306    ; 0b738: v_mad_nc_u64_u32 v[10:11], v6, s97, 0
    dd 0x34240c9f    ; 0b740: v_ashrrev_i32_e32 v18, 31, v6
    dd 0xbf880f9f    ; 0b744: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000006, 0x00000002    ; 0b748: global_load_b128 v[6:9], v[2:3], off
    dd 0xd635000b, 0x042cc312    ; 0b754: v_mad_u32 v11, v18, s97, v11
    dd 0xbfc50000    ; 0b75c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b760: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0b764: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x0411050a    ; 0b768: v_lshl_add_u64 v[2:3], v[10:11], 2, v[4:5]
    dd 0xbf880f9f    ; 0b770: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00000002    ; 0b774: global_load_b128 v[2:5], v[2:3], off
    dd 0xbfc00001    ; 0b780: s_wait_loadcnt 0x1
    dd 0xc9081d06, 0x13141f07    ; 0b784: v_dual_add_f32 v19, v6, v14 :: v_dual_add_f32 v20, v7, v15
    dd 0xcc29400a, 0x1a022108    ; 0b78c: v_pk_add_f32 v[10:11], v[8:9], v[16:17]
    dd 0xbf870091    ; 0b794: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0012, 0x042a2913    ; 0b798: v_max3_num_f32 v18, v19, v20, v10
    dd 0x2c2e1712    ; 0b7a0: v_max_num_f32_e32 v23, v18, v11
    dd 0xbf8701c1    ; 0b7a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e2402fa, 0xff016117    ; 0b7a8: v_mov_b32_dpp v18, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 0b7b0: s_wait_loadcnt 0x0
    dd 0xc9081d02, 0x0e0e1f03    ; 0b7b4: v_dual_add_f32 v14, v2, v14 :: v_dual_add_f32 v15, v3, v15
    dd 0xc9082104, 0x10102305    ; 0b7bc: v_dual_add_f32 v16, v4, v16 :: v_dual_add_f32 v17, v5, v17
    dd 0x2c2a2517    ; 0b7c4: v_max_num_f32_e32 v21, v23, v18
    dd 0xbf870112    ; 0b7c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0012, 0x04421f0e    ; 0b7cc: v_max3_num_f32 v18, v14, v15, v16
    dd 0x7e2c02fa, 0xff016215    ; 0b7d4: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b7dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca942312, 0x12142d15    ; 0b7e0: v_dual_max_num_f32 v18, v18, v17 :: v_dual_max_num_f32 v21, v21, v22
    dd 0x7e2c02fa, 0xff016112    ; 0b7e8: v_mov_b32_dpp v22, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0b7f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016415    ; 0b7f4: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca942d12, 0x16143115    ; 0b7fc: v_dual_max_num_f32 v22, v18, v22 :: v_dual_max_num_f32 v21, v21, v24
    dd 0xbf870111    ; 0b804: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016216    ; 0b808: v_mov_b32_dpp v24, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016815    ; 0b810: v_mov_b32_dpp v25, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0b818: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf28a116, 0x00180115, 0x18001916    ; 0b81c: v_dual_max_num_f32 v22, v22, v24 :: v_dual_max_num_f32 v24, v21, v25
    dd 0x7e2a02fa, 0xff016416    ; 0b828: v_mov_b32_dpp v21, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf881f9f    ; 0b830: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x1900180d    ; 0b834: ds_bpermute_b32 v25, v13, v24
    dd 0x2c2a2b16    ; 0b83c: v_max_num_f32_e32 v21, v22, v21
    dd 0xbf870091    ; 0b840: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e2c02fa, 0xff016815    ; 0b844: v_mov_b32_dpp v22, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c2a2d15    ; 0b84c: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf880f9f    ; 0b850: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0b854: ds_bpermute_b32 v22, v13, v21
    dd 0xbfc60001    ; 0b85c: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0b860: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c303318    ; 0b864: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf870001    ; 0b868: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02023117    ; 0b86c: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0b874: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0b87c: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0b884: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0b888: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0b890: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0b894: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0b89c: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b8a0: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b8a4: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b8a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0b8ac: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0b8b4: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0b8b8: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf870091    ; 0b8c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0b8c4: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0x38306b17    ; 0b8cc: v_or_b32_e32 v24, v23, v53
    dd 0xbfa20696    ; 0b8d0: s_cbranch_scc1 1686
    dd 0xd5010019, 0x00121306    ; 0b8d4: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0b8dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000d, 0x02000d18    ; 0b8e0: v_readlane_b32 s13, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0b8e8: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0b8f0: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0b8f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0b8fc: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0b900: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0b908: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000b, 0x02000d18    ; 0b90c: v_readlane_b32 s11, v24, s6
    dd 0xbe862004    ; 0b914: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0b918: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0b91c: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e83    ; 0b924: v_cmp_ne_u32_e64 s4, 3, v23
    dd 0xd44d0005, 0x02022e82    ; 0b92c: v_cmp_ne_u32_e64 s5, 2, v23
    dd 0x8b026a02    ; 0b934: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0b938: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0b93c: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0b948: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000b, 0x001216ff, 0xff800000    ; 0b954: v_cndmask_b32_e64 v11, 0xff800000, v11, s4
    dd 0xd501000a, 0x001614ff, 0xff800000    ; 0b960: v_cndmask_b32_e64 v10, 0xff800000, v10, s5
    dd 0x8c7e067e    ; 0b96c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 0b970: s_wait_dscnt 0x0
    dd 0x2c2a2d15    ; 0b974: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0b978: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0b97c: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0b984: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0b98c: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0b994: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0b998: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0b9a0: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0b9a4: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0b9ac: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0b9b0: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0b9b4: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0b9b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0b9bc: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0b9c4: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0b9c8: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0b9d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0b9d4: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0b9dc: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20678    ; 0b9e0: s_cbranch_scc1 1656
    dd 0xd5010017, 0x00120b02    ; 0b9e4: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0b9ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000e, 0x02000d16    ; 0b9f0: v_readlane_b32 s14, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0b9f8: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0ba00: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0ba08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0ba0c: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0ba10: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0ba18: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000c, 0x02000d16    ; 0ba1c: v_readlane_b32 s12, v22, s6
    dd 0xbe862004    ; 0ba24: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0ba28: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0ba2c: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0ba34: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0ba3c: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0ba44: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0ba48: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0ba4c: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0ba58: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0ba64: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0ba70: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0ba7c: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0ba84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0ba88: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0ba8c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0ba90: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0ba94: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0ba9c: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0baa4: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0baa8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0baac: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0bab0: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0bab8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0babc: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0bac4: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0bacc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0bad0: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0bad8: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0bae0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0bae4: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0baec: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0baf4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0baf8: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0bb00: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0bb08: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0bb0c: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0bb14: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0bb1c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0bb20: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0bb24: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0bb28: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0bb30: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0bb34: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120005, 0x02023117    ; 0bb38: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0bb40: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0bb48: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0bb50: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0bb54: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0bb5c: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0bb60: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0bb68: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0bb6c: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0bb70: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0bb74: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0bb78: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0bb80: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0bb84: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf8700a1    ; 0bb8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0bb90: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0xbf88ff83    ; 0bb98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38306b17    ; 0bb9c: v_or_b32_e32 v24, v23, v53
    dd 0xbfa2062e    ; 0bba0: s_cbranch_scc1 1582
    dd 0xd5010019, 0x00121306    ; 0bba4: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0bbac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600011, 0x02000d18    ; 0bbb0: v_readlane_b32 s17, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0bbb8: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0bbc0: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0bbc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0bbcc: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0bbd0: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0bbd8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000f, 0x02000d18    ; 0bbdc: v_readlane_b32 s15, v24, s6
    dd 0xbe862004    ; 0bbe4: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0bbe8: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0bbec: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e82    ; 0bbf4: v_cmp_ne_u32_e64 s4, 2, v23
    dd 0xd44d0005, 0x02022e83    ; 0bbfc: v_cmp_ne_u32_e64 s5, 3, v23
    dd 0x8b026a02    ; 0bc04: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0bc08: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0bc0c: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0bc18: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000a, 0x001214ff, 0xff800000    ; 0bc24: v_cndmask_b32_e64 v10, 0xff800000, v10, s4
    dd 0xd501000b, 0x001616ff, 0xff800000    ; 0bc30: v_cndmask_b32_e64 v11, 0xff800000, v11, s5
    dd 0x8c7e067e    ; 0bc3c: s_or_b32 exec_lo, exec_lo, s6
    dd 0x2c2a2d15    ; 0bc40: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0bc44: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0bc48: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0bc50: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0bc58: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0bc60: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0bc64: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0bc6c: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0bc70: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0bc78: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0bc7c: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0bc80: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0bc84: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0bc88: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0bc90: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0bc94: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0bc9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0bca0: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0bca8: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20611    ; 0bcac: s_cbranch_scc1 1553
    dd 0xd5010017, 0x00120b02    ; 0bcb0: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0bcb8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600012, 0x02000d16    ; 0bcbc: v_readlane_b32 s18, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0bcc4: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0bccc: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0bcd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0bcd8: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0bcdc: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0bce4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600010, 0x02000d16    ; 0bce8: v_readlane_b32 s16, v22, s6
    dd 0xbe862004    ; 0bcf0: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0bcf4: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0bcf8: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0bd00: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0bd08: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0bd10: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0bd14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0bd18: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0bd24: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0bd30: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0bd3c: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0bd48: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0bd50: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0bd54: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0bd58: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0bd5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0bd60: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0bd68: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0bd70: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0bd74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0bd78: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0bd7c: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0bd84: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0bd88: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0bd90: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0bd98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0bd9c: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0bda4: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0bdac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0bdb0: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0bdb8: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0bdc0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0bdc4: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0bdcc: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0bdd4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0bdd8: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0bde0: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0bde8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0bdec: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0bdf0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0bdf4: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0bdfc: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0be00: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120004, 0x02023117    ; 0be04: v_cmp_eq_f32_e64 s4, v23, v24
    dd 0xd4120003, 0x0202310b    ; 0be0c: v_cmp_eq_f32_e64 s3, v11, v24
    dd 0x7c24310a    ; 0be14: v_cmp_eq_f32_e32 vcc_lo, v10, v24
    dd 0xd4120005, 0x02023114    ; 0be18: v_cmp_eq_f32_e64 s5, v20, v24
    dd 0xd4120002, 0x02023113    ; 0be20: v_cmp_eq_f32_e64 s2, v19, v24
    dd 0xbe870804    ; 0be28: s_ctz_i32_b32 s7, s4
    dd 0xd501000a, 0x000d0680    ; 0be2c: v_cndmask_b32_e64 v10, 0, 3, s3
    dd 0xbf078004    ; 0be34: s_cmp_lg_u32 s4, 0
    dd 0x98088007    ; 0be38: s_cselect_b32 s8, s7, 0
    dd 0x8106c104    ; 0be3c: s_add_co_i32 s6, s4, -1
    dd 0xbf8700a1    ; 0be40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x01a9050a    ; 0be44: v_cndmask_b32_e64 v10, v10, 2, vcc_lo
    dd 0x8b060604    ; 0be4c: s_and_b32 s6, s4, s6
    dd 0xd501000a, 0x0015030a    ; 0be50: v_cndmask_b32_e64 v10, v10, 1, s5
    dd 0xbf870091    ; 0be58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x0009010a    ; 0be5c: v_cndmask_b32_e64 v10, v10, 0, s2
    dd 0x38146b0a    ; 0be64: v_or_b32_e32 v10, v10, v53
    dd 0xbfa205c8    ; 0be68: s_cbranch_scc1 1480
    dd 0xcf289115, 0x00160106, 0x0903090b    ; 0be6c: v_dual_max_num_f32 v11, v21, v22 :: v_dual_cndmask_b32 v9, v6, v9, s3
    dd 0xbf870112    ; 0be78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600014, 0x0200110a    ; 0be7c: v_readlane_b32 s20, v10, s8
    dd 0xd4120007, 0x02021712    ; 0be84: v_cmp_eq_f32_e64 s7, v18, v11
    dd 0xbf870003    ; 0be8c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02101109    ; 0be90: v_cndmask_b32_e32 v8, v9, v8, vcc_lo
    dd 0xd4120006, 0x02021711    ; 0be94: v_cmp_eq_f32_e64 s6, v17, v11
    dd 0xd4120004, 0x02021710    ; 0be9c: v_cmp_eq_f32_e64 s4, v16, v11
    dd 0xd4120003, 0x0202170f    ; 0bea4: v_cmp_eq_f32_e64 s3, v15, v11
    dd 0x7c24170e    ; 0beac: v_cmp_eq_f32_e32 vcc_lo, v14, v11
    dd 0xd5010007, 0x00160f08    ; 0beb0: v_cndmask_b32_e64 v7, v8, v7, s5
    dd 0xd5010008, 0x00190680    ; 0beb8: v_cndmask_b32_e64 v8, 0, 3, s6
    dd 0xbe850807    ; 0bec0: s_ctz_i32_b32 s5, s7
    dd 0xbf078007    ; 0bec4: s_cmp_lg_u32 s7, 0
    dd 0xbf870112    ; 0bec8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010006, 0x000a0d07    ; 0becc: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010007, 0x00110508    ; 0bed4: v_cndmask_b32_e64 v7, v8, 2, s4
    dd 0x98158005    ; 0bedc: s_cselect_b32 s21, s5, 0
    dd 0x8102c107    ; 0bee0: s_add_co_i32 s2, s7, -1
    dd 0xbf870112    ; 0bee4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x02001106    ; 0bee8: v_readlane_b32 s19, v6, s8
    dd 0xd5010006, 0x000d0307    ; 0bef0: v_cndmask_b32_e64 v6, v7, 1, s3
    dd 0x8b020207    ; 0bef8: s_and_b32 s2, s7, s2
    dd 0xbf870091    ; 0befc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x01a90106    ; 0bf00: v_cndmask_b32_e64 v6, v6, 0, vcc_lo
    dd 0x380c6b06    ; 0bf08: v_or_b32_e32 v6, v6, v53
    dd 0xbfa205c5    ; 0bf0c: s_cbranch_scc1 1477
    dd 0xd44a0005, 0x02020280    ; 0bf10: v_cmp_eq_u32_e64 s5, 0, v1
    dd 0xd44a0007, 0x02020281    ; 0bf18: v_cmp_eq_u32_e64 s7, 1, v1
    dd 0xd44a0008, 0x02020282    ; 0bf20: v_cmp_eq_u32_e64 s8, 2, v1
    dd 0xd5010005, 0x001a0b02    ; 0bf28: v_cndmask_b32_e64 v5, v2, v5, s6
    dd 0xd7600006, 0x02002b06    ; 0bf30: v_readlane_b32 s6, v6, s21
    dd 0xd44c0002, 0x02020283    ; 0bf38: v_cmp_gt_u32_e64 s2, 3, v1
    dd 0xd5010006, 0x00141880    ; 0bf40: v_cndmask_b32_e64 v6, 0, s12, s5
    dd 0xd5010007, 0x00141680    ; 0bf48: v_cndmask_b32_e64 v7, 0, s11, s5
    dd 0xd5010008, 0x00141c80    ; 0bf50: v_cndmask_b32_e64 v8, 0, s14, s5
    dd 0xd5010009, 0x00141a80    ; 0bf58: v_cndmask_b32_e64 v9, 0, s13, s5
    dd 0xd5010004, 0x00120905    ; 0bf60: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010005, 0x001c2106    ; 0bf68: v_cndmask_b32_e64 v5, v6, s16, s7
    dd 0xd5010006, 0x001c1f07    ; 0bf70: v_cndmask_b32_e64 v6, v7, s15, s7
    dd 0xd5010007, 0x001c2508    ; 0bf78: v_cndmask_b32_e64 v7, v8, s18, s7
    dd 0xd5010009, 0x001c2309    ; 0bf80: v_cndmask_b32_e64 v9, v9, s17, s7
    dd 0xd5010003, 0x000e0704    ; 0bf88: v_cndmask_b32_e64 v3, v4, v3, s3
    dd 0x861b9f1a    ; 0bf90: s_ashr_i32 s27, s26, 31
    dd 0xd501000b, 0x00202706    ; 0bf94: v_cndmask_b32_e64 v11, v6, s19, s8
    dd 0xd5010008, 0x00200d07    ; 0bf9c: v_cndmask_b32_e64 v8, v7, s6, s8
    dd 0xd501000a, 0x00202909    ; 0bfa4: v_cndmask_b32_e64 v10, v9, s20, s8
    dd 0x02040503    ; 0bfac: v_cndmask_b32_e32 v2, v3, v2, vcc_lo
    dd 0xaa84831a    ; 0bfb0: s_mul_u64 s[4:5], s[26:27], 3
    dd 0xbf870091    ; 0bfb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02002b02    ; 0bfb8: v_readlane_b32 s3, v2, s21
    dd 0xd5010009, 0x00200705    ; 0bfc0: v_cndmask_b32_e64 v9, v5, s3, s8
    dd 0xbe862002    ; 0bfc8: s_and_saveexec_b32 s6, s2
    dd 0xbfa5047c    ; 0bfcc: s_cbranch_execz 1148
    dd 0xd60b0002, 0x04050733    ; 0bfd0: v_mad_u32_u24 v2, v51, 3, v1
    dd 0x7e060280    ; 0bfd8: v_mov_b32_e32 v3, 0
    dd 0xa007800b    ; 0bfdc: s_add_f32 s7, s11, 0
    dd 0x8b087e2a    ; 0bfe0: s_and_b32 s8, s42, exec_lo
    dd 0xbf88ff83    ; 0bfe4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x301a0482    ; 0bfe8: v_lshlrev_b32_e32 v13, 2, v2
    dd 0x50080404    ; 0bfec: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0070f07    ; 0bff0: s_add_f32 s7, s7, s15
    dd 0xbf881f9f    ; 0bff4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0d    ; 0bff8: ds_store_b32 v13, v10 offset:29696
    dd 0xa0071307    ; 0c000: s_add_f32 s7, s7, s19
    dd 0x3e080882    ; 0c004: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0c008: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa007ff07, 0x1e3ce508    ; 0c00c: s_add_f32 s7, s7, 0x1e3ce508
    dd 0x500c085a    ; 0c014: v_add_nc_u64_e32 v[6:7], s[90:91], v[4:5]
    dd 0x5008085c    ; 0c018: v_add_nc_u64_e32 v[4:5], s[92:93], v[4:5]
    dd 0xbf870129    ; 0c01c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x042c0e07    ; 0c020: v_div_scale_f32 v3, null, s7, s7, v11
    dd 0xd6fc6a0e, 0x042c0f0b    ; 0c028: v_div_scale_f32 v14, vcc_lo, v11, s7, v11
    dd 0x7e1e5503    ; 0c030: v_rcp_f32_e32 v15, v3
    dd 0x7e000000    ; 0c034: v_nop
    dd 0xbf870095    ; 0c038: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x23ca1f03    ; 0c03c: v_fma_f32 v16, -v3, v15, 1.0
    dd 0x561e1f10    ; 0c044: v_fmac_f32_e32 v15, v16, v15
    dd 0xbf870091    ; 0c048: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10201f0e    ; 0c04c: v_mul_f32_e32 v16, v14, v15
    dd 0xd6130011, 0x243a2103    ; 0c050: v_fma_f32 v17, -v3, v16, v14
    dd 0xbf870091    ; 0c058: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56201f11    ; 0c05c: v_fmac_f32_e32 v16, v17, v15
    dd 0xd6130003, 0x243a2103    ; 0c060: v_fma_f32 v3, -v3, v16, v14
    dd 0xbf870091    ; 0c068: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x04421f03    ; 0c06c: v_div_fmas_f32 v3, v3, v15, v16
    dd 0xd6270003, 0x042c0f03    ; 0c074: v_div_fixup_f32 v3, v3, s7, v11
    dd 0xbf870001    ; 0c07c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060667    ; 0c080: v_mul_f32_e32 v3, s103, v3
    dd 0xbfa1043a    ; 0c084: s_cbranch_scc0 1082
    dd 0xbf880f9f    ; 0c088: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 0c08c: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0c098: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0c0a4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c0a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38081aff, 0x00011c00    ; 0c0ac: v_or_b32_e32 v4, 0x11c00, v13
    dd 0x4a0a1aff, 0x00011d80    ; 0c0b4: v_add_nc_u32_e32 v5, 0x11d80, v13
    dd 0xbf881f9f    ; 0c0bc: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 0c0c0: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 0c0c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0c0cc: ds_store_b32 v5, v3
    dd 0xbfa0042e    ; 0c0d4: s_branch 1070
    dd 0x7e120280    ; 0c0d8: v_mov_b32_e32 v9, 0
    dd 0xbe820080    ; 0c0dc: s_mov_b32 s2, 0
    dd 0xbf870009    ; 0c0e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 0c0e4: s_cmp_eq_u32 s2, 1
    dd 0x986a80c1    ; 0c0e8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068202    ; 0c0ec: s_cmp_eq_u32 s2, 2
    dd 0x02100702    ; 0c0f0: v_cndmask_b32_e32 v8, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0c0f4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068302    ; 0c0f8: s_cmp_eq_u32 s2, 3
    dd 0x980180c1    ; 0c0fc: s_cselect_b32 s1, -1, 0
    dd 0xbf8700c1    ; 0c100: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02100908    ; 0c104: v_cndmask_b32_e32 v8, v8, v4, vcc_lo
    dd 0xbf068402    ; 0c108: s_cmp_eq_u32 s2, 4
    dd 0x986a80c1    ; 0c10c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068502    ; 0c110: s_cmp_eq_u32 s2, 5
    dd 0xd5010008, 0x00060b08    ; 0c114: v_cndmask_b32_e64 v8, v8, v5, s1
    dd 0x980180c1    ; 0c11c: s_cselect_b32 s1, -1, 0
    dd 0x81028102    ; 0c120: s_add_co_i32 s2, s2, 1
    dd 0xbf870099    ; 0c124: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf060262    ; 0c128: s_cmp_eq_u32 s98, s2
    dd 0x02100d08    ; 0c12c: v_cndmask_b32_e32 v8, v8, v6, vcc_lo
    dd 0xbf88ff83    ; 0c130: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0c134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x00060f08    ; 0c138: v_cndmask_b32_e64 v10, v8, v7, s1
    dd 0x3416149f    ; 0c140: v_ashrrev_i32_e32 v11, 31, v10
    dd 0xbf870001    ; 0c144: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0439050a    ; 0c148: v_lshl_add_u64 v[10:11], v[10:11], 2, v[14:15]
    dd 0xbf880f9f    ; 0c150: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000008, 0x0000000a    ; 0c154: global_load_b32 v8, v[10:11], off
    dd 0xbfc00000    ; 0c160: s_wait_loadcnt 0x0
    dd 0x06121109    ; 0c164: v_add_f32_e32 v9, v9, v8
    dd 0xbfa1ffdd    ; 0c168: s_cbranch_scc0 65501
    dd 0xd72c0008, 0x0200c500    ; 0c16c: v_mul_lo_u32 v8, v0, s98
    dd 0x861b9f1a    ; 0c174: s_ashr_i32 s27, s26, 31
    dd 0xbe830080    ; 0c178: s_mov_b32 s3, 0
    dd 0x062412ff, 0x1e3ce508    ; 0c17c: v_add_f32_e32 v18, 0x1e3ce508, v9
    dd 0xbf068162    ; 0c184: s_cmp_eq_u32 s98, 1
    dd 0x7e120280    ; 0c188: v_mov_b32_e32 v9, 0
    dd 0x980180c1    ; 0c18c: s_cselect_b32 s1, -1, 0
    dd 0xbe820062    ; 0c190: s_mov_b32 s2, s98
    dd 0x30261082    ; 0c194: v_lshlrev_b32_e32 v19, 2, v8
    dd 0xaa84021a    ; 0c198: s_mul_u64 s[4:5], s[26:27], s[2:3]
    dd 0xbf88ff83    ; 0c19c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3e141082    ; 0c1a0: v_lshlrev_b64_e32 v[10:11], 2, v[8:9]
    dd 0xbf870091    ; 0c1a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd652000c, 0x04290404    ; 0c1a8: v_lshl_add_u64 v[12:13], s[4:5], 2, v[10:11]
    dd 0x5014185a    ; 0c1b0: v_add_nc_u64_e32 v[10:11], s[90:91], v[12:13]
    dd 0x5018185c    ; 0c1b4: v_add_nc_u64_e32 v[12:13], s[92:93], v[12:13]
    dd 0xbfa0001e    ; 0c1b8: s_branch 30
    dd 0xee06807c, 0x08080000, 0x0000000a    ; 0c1bc: global_store_b32 v[10:11], v16, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0c1c8: s_wait_xcnt 0x0
    dd 0xbf880f9f    ; 0c1cc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x0000000c    ; 0c1d0: global_store_b32 v[12:13], v9, off scope:SCOPE_DEV
    dd 0xbf88ff83    ; 0c1dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50141484    ; 0c1e0: v_add_nc_u64_e32 v[10:11], 4, v[10:11]
    dd 0xbfc50000    ; 0c1e4: s_wait_xcnt 0x0
    dd 0x50181884    ; 0c1e8: v_add_nc_u64_e32 v[12:13], 4, v[12:13]
    dd 0xcf410003, 0x00080084, 0x13001309    ; 0c1ec: v_dual_add_nc_u32 v9, s3, v8 :: v_dual_add_nc_u32 v19, 4, v19
    dd 0x81038103    ; 0c1f8: s_add_co_i32 s3, s3, 1
    dd 0xbf870099    ; 0c1fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf060362    ; 0c200: s_cmp_eq_u32 s98, s3
    dd 0x32221283    ; 0c204: v_lshrrev_b32_e32 v17, 3, v9
    dd 0xd5180009, 0x02010309    ; 0c208: v_lshlrev_b32_e64 v9, v9, 1
    dd 0xbf870092    ; 0c210: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0x1ffffffc    ; 0c214: v_and_b32_e32 v17, 0x1ffffffc, v17
    dd 0xd6350010, 0x04451910    ; 0c21c: v_mad_u32 v16, v16, 12, v17
    dd 0xbf880f9f    ; 0c224: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000910    ; 0c228: ds_or_b32 v16, v9 offset:25088
    dd 0xbfa20052    ; 0c230: s_cbranch_scc1 82
    dd 0xbf068103    ; 0c234: s_cmp_eq_u32 s3, 1
    dd 0x986a80c1    ; 0c238: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068203    ; 0c23c: s_cmp_eq_u32 s3, 2
    dd 0xbf88ff83    ; 0c240: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02120702    ; 0c244: v_cndmask_b32_e32 v9, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0c248: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068303    ; 0c24c: s_cmp_eq_u32 s3, 3
    dd 0x980280c1    ; 0c250: s_cselect_b32 s2, -1, 0
    dd 0xbf8700c1    ; 0c254: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02120909    ; 0c258: v_cndmask_b32_e32 v9, v9, v4, vcc_lo
    dd 0xbf068403    ; 0c25c: s_cmp_eq_u32 s3, 4
    dd 0x986a80c1    ; 0c260: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068503    ; 0c264: s_cmp_eq_u32 s3, 5
    dd 0xd5010009, 0x000a0b09    ; 0c268: v_cndmask_b32_e64 v9, v9, v5, s2
    dd 0x980280c1    ; 0c270: s_cselect_b32 s2, -1, 0
    dd 0x8b047e2a    ; 0c274: s_and_b32 s4, s42, exec_lo
    dd 0xbf870091    ; 0c278: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02120d09    ; 0c27c: v_cndmask_b32_e32 v9, v9, v6, vcc_lo
    dd 0xd5010010, 0x000a0f09    ; 0c280: v_cndmask_b32_e64 v16, v9, v7, s2
    dd 0xbf870001    ; 0c288: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3422209f    ; 0c28c: v_ashrrev_i32_e32 v17, 31, v16
    dd 0xbf881f9f    ; 0c290: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00001013    ; 0c294: ds_store_b32 v19, v16 offset:29696
    dd 0xd6520014, 0x04390510    ; 0c29c: v_lshl_add_u64 v[20:21], v[16:17], 2, v[14:15]
    dd 0xbf880f9f    ; 0c2a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000009, 0x00000014    ; 0c2a8: global_load_b32 v9, v[20:21], off
    dd 0xbfc00000    ; 0c2b4: s_wait_loadcnt 0x0
    dd 0xd6fc7c11, 0x04262512    ; 0c2b8: v_div_scale_f32 v17, null, v18, v18, v9
    dd 0xbf88ff83    ; 0c2c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 0c2c4: s_wait_xcnt 0x0
    dd 0xd6fc6a14, 0x04262509    ; 0c2c8: v_div_scale_f32 v20, vcc_lo, v9, v18, v9
    dd 0xbf8702a2    ; 0c2d0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e2a5511    ; 0c2d4: v_rcp_f32_e32 v21, v17
    dd 0x7e000000    ; 0c2d8: v_nop
    dd 0xd6130016, 0x23ca2b11    ; 0c2dc: v_fma_f32 v22, -v17, v21, 1.0
    dd 0xbf870091    ; 0c2e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2b16    ; 0c2e8: v_fmac_f32_e32 v21, v22, v21
    dd 0x102c2b14    ; 0c2ec: v_mul_f32_e32 v22, v20, v21
    dd 0xbf870091    ; 0c2f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130017, 0x24522d11    ; 0c2f4: v_fma_f32 v23, -v17, v22, v20
    dd 0x562c2b17    ; 0c2fc: v_fmac_f32_e32 v22, v23, v21
    dd 0xbf870091    ; 0c300: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x24522d11    ; 0c304: v_fma_f32 v17, -v17, v22, v20
    dd 0xd6370011, 0x045a2b11    ; 0c30c: v_div_fmas_f32 v17, v17, v21, v22
    dd 0xbf870091    ; 0c314: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270011, 0x04262511    ; 0c318: v_div_fixup_f32 v17, v17, v18, v9
    dd 0xd5010009, 0x00061311    ; 0c320: v_cndmask_b32_e64 v9, v17, v9, s1
    dd 0xbf870001    ; 0c328: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10121267    ; 0c32c: v_mul_f32_e32 v9, s103, v9
    dd 0xbfa1ffa2    ; 0c330: s_cbranch_scc0 65442
    dd 0xee06807c, 0x08000000, 0x0000000a    ; 0c334: global_store_b32 v[10:11], v16, off
    dd 0xbf880f9f    ; 0c340: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x0000000c    ; 0c344: global_store_b32 v[12:13], v9, off
    dd 0x4a2226ff, 0x00011c00    ; 0c350: v_add_nc_u32_e32 v17, 0x11c00, v19
    dd 0x4a2826ff, 0x00011d80    ; 0c358: v_add_nc_u32_e32 v20, 0x11d80, v19
    dd 0xbf881f9f    ; 0c360: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00001011    ; 0c364: ds_store_b32 v17, v16
    dd 0xbf880f9f    ; 0c36c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000914    ; 0c370: ds_store_b32 v20, v9
    dd 0xbfa0ff98    ; 0c378: s_branch 65432
    dd 0x8c7e127e    ; 0c37c: s_or_b32 exec_lo, exec_lo, s18
    dd 0xbfa0f261    ; 0c380: s_branch 62049
    dd 0xbe832002    ; 0c384: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 0c388: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0d037e    ; 0c38c: s_xor_b32 s13, exec_lo, s3
    dd 0xbfa50072    ; 0c390: s_cbranch_execz 114
    dd 0xbfc00000    ; 0c394: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0c398: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451083, 0x00000082, 0x02000001    ; 0c39c: v_dual_lshlrev_b32 v1, 3, v0 :: v_dual_lshlrev_b32 v2, 2, v0
    dd 0x7c920081    ; 0c3a8: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490003, 0x02020083    ; 0c3ac: v_cmp_lt_u32_e64 s3, 3, v0
    dd 0xd4490004, 0x02020087    ; 0c3b4: v_cmp_lt_u32_e64 s4, 7, v0
    dd 0xd4490005, 0x0202008f    ; 0c3bc: v_cmp_lt_u32_e64 s5, 15, v0
    dd 0xd44a0006, 0x0202009f    ; 0c3c4: v_cmp_eq_u32_e64 s6, 31, v0
    dd 0x4a0602ff, 0x00013700    ; 0c3cc: v_add_nc_u32_e32 v3, 0x13700, v1
    dd 0x4a0804ff, 0x0000007c    ; 0c3d4: v_add_nc_u32_e32 v4, 0x7c, v2
    dd 0x4a0a04ff, 0x00000078    ; 0c3dc: v_add_nc_u32_e32 v5, 0x78, v2
    dd 0x4a0c04ff, 0x00000070    ; 0c3e4: v_add_nc_u32_e32 v6, 0x70, v2
    dd 0xbe8e00ff, 0x00000060    ; 0c3ec: s_mov_b32 s14, 0x60
    dd 0xbf870009    ; 0c3f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41200e, 0x000200c0, 0x08140207    ; 0c3f8: v_dual_add_nc_u32 v7, s14, v2 :: v_dual_bitop2_b32 v8, 64, v2 bitop3:0x14
    dd 0x4a1202ff, 0x00013a00    ; 0c404: v_add_nc_u32_e32 v9, 0x13a00, v1
    dd 0x360208ff, 0x0000007c    ; 0c40c: v_and_b32_e32 v1, 0x7c, v4
    dd 0x36080aff, 0x0000007c    ; 0c414: v_and_b32_e32 v4, 0x7c, v5
    dd 0x360a0cff, 0x0000007c    ; 0c41c: v_and_b32_e32 v5, 0x7c, v6
    dd 0x360c0eff, 0x0000007c    ; 0c424: v_and_b32_e32 v6, 0x7c, v7
    dd 0x91077e07    ; 0c42c: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b060c06    ; 0c430: s_and_b32 s6, s6, s12
    dd 0xbf885f9f    ; 0c434: s_wait_alu depctr_va_vdst(5)
    dd 0xd9d80000, 0x02000003    ; 0c438: ds_load_b64 v[2:3], v3
    dd 0x8c070607    ; 0c440: s_or_b32 s7, s7, s6
    dd 0xbfc60000    ; 0c444: s_wait_dscnt 0x0
    dd 0xcf555090, 0x00020090, 0x0a000307    ; 0c448: v_dual_lshrrev_b32 v7, 16, v2 :: v_dual_lshrrev_b32 v10, 16, v3
    dd 0x361604ff, 0x0000ffff    ; 0c454: v_and_b32_e32 v11, 0xffff, v2
    dd 0xbf88ff83    ; 0c45c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360606ff, 0x0000ffff    ; 0c460: v_and_b32_e32 v3, 0xffff, v3
    dd 0xbf870092    ; 0c468: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf450090, 0x00020107, 0x07000b02    ; 0c46c: v_dual_lshlrev_b32 v2, 16, v2 :: v_dual_add_nc_u32 v7, v7, v11
    dd 0x4a160707    ; 0c478: v_add_nc_u32_e32 v11, v7, v3
    dd 0xbf870001    ; 0c47c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a06150b    ; 0c480: v_add_nc_u32_e32 v3, v11, v10
    dd 0xbf880f9f    ; 0c484: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x01000301    ; 0c488: ds_bpermute_b32 v1, v1, v3
    dd 0xbfc60000    ; 0c490: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c494: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010001, 0x00010101    ; 0c498: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0c4a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020701    ; 0c4a4: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbf880f9f    ; 0c4a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000104    ; 0c4ac: ds_bpermute_b32 v4, v4, v1
    dd 0xbfc60000    ; 0c4b4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c4b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02080880    ; 0c4bc: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xbf870001    ; 0c4c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c4c4: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c4c8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000105    ; 0c4cc: ds_bpermute_b32 v4, v5, v1
    dd 0xbfc60000    ; 0c4d4: s_wait_dscnt 0x0
    dd 0xd5010004, 0x000e0880    ; 0c4d8: v_cndmask_b32_e64 v4, 0, v4, s3
    dd 0xbf88ff83    ; 0c4e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0c4e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c4e8: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c4ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000106    ; 0c4f0: ds_bpermute_b32 v4, v6, v1
    dd 0xbfc60000    ; 0c4f8: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00120880    ; 0c4fc: v_cndmask_b32_e64 v4, 0, v4, s4
    dd 0xbf88ff83    ; 0c504: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0c508: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0c50c: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0c510: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000108    ; 0c514: ds_bpermute_b32 v4, v8, v1
    dd 0xbfc60000    ; 0c51c: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00160880    ; 0c520: v_cndmask_b32_e64 v4, 0, v4, s5
    dd 0xbf88ff83    ; 0c528: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0c52c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020304    ; 0c530: v_add_nc_u32_e32 v1, v4, v1
    dd 0x4c080701    ; 0c534: v_sub_nc_u32_e32 v4, v1, v3
    dd 0xbf870131    ; 0c538: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x4a060f04    ; 0c53c: v_add_nc_u32_e32 v3, v4, v7
    dd 0x4a0a1704    ; 0c540: v_add_nc_u32_e32 v5, v4, v11
    dd 0xcc0a4002, 0x0a020902    ; 0c544: v_pk_add_u16 v2, v2, v4 op_sel_hi:[1,0]
    dd 0x7f063905    ; 0c54c: v_mov_b16_e32 v3.h, v5.l
    dd 0xbf880f9f    ; 0c550: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340000, 0x00000209    ; 0c554: ds_store_b64 v9, v[2:3]
    dd 0x8c7e0d7e    ; 0c55c: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbfa0f850    ; 0c560: s_branch 63568
    dd 0x8c7e037e    ; 0c564: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0f79b    ; 0c568: s_branch 63387
    dd 0x8c7e0a7e    ; 0c56c: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e714    ; 0c570: s_branch 59156
    dd 0xbe81007e    ; 0c574: s_mov_b32 s1, exec_lo
    dd 0x7d88000d    ; 0c578: v_cmpx_gt_i32_e32 s13, v0
    dd 0xbfa50125    ; 0c57c: s_cbranch_execz 293
    dd 0xa982ff5e, 0x00000050    ; 0c580: s_add_nc_u64 s[2:3], s[94:95], 0x50
    dd 0xbe840080    ; 0c588: s_mov_b32 s4, 0
    dd 0x7e0a0280    ; 0c58c: v_mov_b32_e32 v5, 0
    dd 0xbe880080    ; 0c590: s_mov_b32 s8, 0
    dd 0xbfa0001a    ; 0c594: s_branch 26
    dd 0x8c7e097e    ; 0c598: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf88ff83    ; 0c59c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30080282    ; 0c5a0: v_lshlrev_b32_e32 v4, 2, v1
    dd 0xbf870001    ; 0c5a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004090e    ; 0c5a8: v_add_nc_u64_e32 v[2:3], v[14:15], v[4:5]
    dd 0xbf880f9f    ; 0c5ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001002    ; 0c5b0: global_store_b32 v[2:3], v6, off offset:16
    dd 0xbfc00000    ; 0c5bc: s_wait_loadcnt 0x0
    dd 0xbf850001    ; 0c5c0: s_clause 0x1
    dd 0xee06807c, 0x08000000, 0x00005002    ; 0c5c4: global_store_b32 v[2:3], v16, off offset:80
    dd 0xee06807c, 0x00000000, 0x00009002    ; 0c5d0: global_store_b32 v[2:3], v0, off offset:144
    dd 0xbfc50000    ; 0c5dc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c5e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0000ff, 0x00000100    ; 0c5e4: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0xbf8704a1    ; 0c5ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c86000d    ; 0c5f0: v_cmp_le_i32_e32 vcc_lo, s13, v0
    dd 0x8c08086a    ; 0c5f4: s_or_b32 s8, vcc_lo, s8
    dd 0x917e087e    ; 0c5f8: s_and_not1_b32 exec_lo, exec_lo, s8
    dd 0xbfa50105    ; 0c5fc: s_cbranch_execz 261
    dd 0xd72c0004, 0x02001900    ; 0c600: v_mul_lo_u32 v4, v0, s12
    dd 0xbf88ff83    ; 0c608: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020305    ; 0c60c: v_mov_b32_e32 v1, v5
    dd 0xbf870191    ; 0c610: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e040082    ; 0c614: v_lshlrev_b64_e32 v[2:3], 2, v[0:1]
    dd 0xcf555091, 0x00040095, 0x01000406    ; 0c618: v_dual_lshrrev_b32 v6, 17, v4 :: v_dual_lshrrev_b32 v1, 21, v4
    dd 0xbf870002    ; 0c624: s_delay_alu instid0(VALU_DEP_2)
    dd 0x5010045a    ; 0c628: v_add_nc_u64_e32 v[8:9], s[90:91], v[2:3]
    dd 0x5014040a    ; 0c62c: v_add_nc_u64_e32 v[10:11], s[10:11], v[2:3]
    dd 0x5018045c    ; 0c630: v_add_nc_u64_e32 v[12:13], s[92:93], v[2:3]
    dd 0xbf880f9f    ; 0c634: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000008    ; 0c638: global_load_b32 v2, v[8:9], off
    dd 0xee05007c, 0x00000004, 0x0000000a    ; 0c644: global_load_b32 v4, v[10:11], off
    dd 0xee05007c, 0x00000010, 0x0000000c    ; 0c650: global_load_b32 v16, v[12:13], off
    dd 0xbfc00002    ; 0c65c: s_wait_loadcnt 0x2
    dd 0x30060481    ; 0c660: v_lshlrev_b32_e32 v3, 1, v2
    dd 0xbf870001    ; 0c664: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0001, 0x040dff01, 0x00000300    ; 0c668: v_mad_u32_u24 v1, v1, 0x300, v3
    dd 0x4a0606ff, 0x00013a00    ; 0c674: v_add_nc_u32_e32 v3, 0x13a00, v3
    dd 0xbf881f9f    ; 0c67c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x01000001    ; 0c680: ds_load_u16 v1, v1 offset:29696
    dd 0xbfc50002    ; 0c688: s_wait_xcnt 0x2
    dd 0xbf880f83    ; 0c68c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x08000003    ; 0c690: ds_load_u16 v8, v3
    dd 0xbfc80101    ; 0c698: s_wait_loadcnt_dscnt 0x101
    dd 0x4a0e0304    ; 0c69c: v_add_nc_u32_e32 v7, v4, v1
    dd 0xbf8700a1    ; 0c6a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0007008f, 0x01400704    ; 0c6a4: v_dual_lshrrev_b32 v4, 4, v7 :: v_dual_bitop2_b32 v1, 15, v7 bitop3:0x40
    dd 0xbfc60000    ; 0c6b0: s_wait_dscnt 0x0
    dd 0x4a081104    ; 0c6b4: v_add_nc_u32_e32 v4, v4, v8
    dd 0xbf870001    ; 0c6b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000e, 0x0179ff04, 0x000000d0    ; 0c6bc: v_mad_nc_u64_u32 v[14:15], v4, 0xd0, s[94:95]
    dd 0xbe89007e    ; 0c6c8: s_mov_b32 s9, exec_lo
    dd 0xbfc50000    ; 0c6cc: s_wait_xcnt 0x0
    dd 0x7d940280    ; 0c6d0: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa5ffb0    ; 0c6d4: s_cbranch_execz 65456
    dd 0xbf88ff83    ; 0c6d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0xfffffa00    ; 0c6dc: v_add_nc_u32_e32 v3, 0xfffffa00, v3
    dd 0xbf880f9f    ; 0c6e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000003    ; 0c6e8: ds_load_u16 v3, v3
    dd 0xbfc60000    ; 0c6f0: s_wait_dscnt 0x0
    dd 0x4c140f03    ; 0c6f4: v_sub_nc_u32_e32 v10, v3, v7
    dd 0xbf870001    ; 0c6f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981490    ; 0c6fc: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbf88ff83    ; 0c700: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26061490    ; 0c704: v_min_u32_e32 v3, 16, v10
    dd 0xbf880f9f    ; 0c708: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000e    ; 0c70c: global_store_b128 v[14:15], v[2:5], off
    dd 0xbfc50000    ; 0c718: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0c71c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff9d    ; 0c720: s_cbranch_execz 65437
    dd 0xbf88ff83    ; 0c724: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040683    ; 0c728: v_add_nc_u32_e32 v2, 3, v3
    dd 0xbf8700a1    ; 0c72c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3616049c    ; 0c730: v_and_b32_e32 v11, 28, v2
    dd 0xbe85007e    ; 0c734: s_mov_b32 s5, exec_lo
    dd 0x7d98070b    ; 0c738: v_cmpx_gt_u32_e32 v11, v3
    dd 0xbfa50020    ; 0c73c: s_cbranch_execz 32
    dd 0x4c0e070b    ; 0c740: v_sub_nc_u32_e32 v7, v11, v3
    dd 0x7c981490    ; 0c744: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe860080    ; 0c748: s_mov_b32 s6, 0
    dd 0xca120105, 0x03021490    ; 0c74c: v_dual_mov_b32 v3, v5 :: v_dual_cndmask_b32 v2, 16, v10
    dd 0xbf870091    ; 0c754: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 0c758: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0c75c: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0xbf870001    ; 0c768: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040402    ; 0c76c: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0c770: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0c774: s_clause 0x2
    dd 0xee06807c, 0x03000000, 0xffffc002    ; 0c778: global_store_b32 v[2:3], v6, off offset:-64
    dd 0xee06807c, 0x02800000, 0x00000002    ; 0c784: global_store_b32 v[2:3], v5, off
    dd 0xee06807c, 0x02800000, 0x00004002    ; 0c790: global_store_b32 v[2:3], v5, off offset:64
    dd 0xbfc50000    ; 0c79c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c7a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040484    ; 0c7a4: v_add_nc_u64_e32 v[2:3], 4, v[2:3]
    dd 0x4a0e0ec1    ; 0c7a8: v_add_nc_u32_e32 v7, -1, v7
    dd 0xbf8704a1    ; 0c7ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e80    ; 0c7b0: v_cmp_eq_u32_e32 vcc_lo, 0, v7
    dd 0x8c06066a    ; 0c7b4: s_or_b32 s6, vcc_lo, s6
    dd 0x917e067e    ; 0c7b8: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffec    ; 0c7bc: s_cbranch_execnz 65516
    dd 0x8c7e057e    ; 0c7c0: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c981690    ; 0c7c4: v_cmp_gt_u32_e32 vcc_lo, 16, v11
    dd 0x8b7e6a7e    ; 0c7c8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff72    ; 0c7cc: s_cbranch_execz 65394
    dd 0xca100106, 0x07080106    ; 0c7d0: v_dual_mov_b32 v7, v6 :: v_dual_mov_b32 v8, v6
    dd 0xcf210106, 0x000000c4, 0x11000b09    ; 0c7d8: v_dual_mov_b32 v9, v6 :: v_dual_add_nc_u32 v17, -4, v11
    dd 0x7e060305    ; 0c7e4: v_mov_b32_e32 v3, v5
    dd 0x7c981490    ; 0c7e8: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe850004    ; 0c7ec: s_mov_b32 s5, s4
    dd 0xbe860004    ; 0c7f0: s_mov_b32 s6, s4
    dd 0xbe870004    ; 0c7f4: s_mov_b32 s7, s4
    dd 0xbe8e0080    ; 0c7f8: s_mov_b32 s14, 0
    dd 0x02041490    ; 0c7fc: v_cndmask_b32_e32 v2, 16, v10, vcc_lo
    dd 0x7e183a06    ; 0c800: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 0c804: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xbf870093    ; 0c808: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460002, 0x02310502    ; 0c80c: v_lshl_add_u32 v2, v2, 2, 12
    dd 0x360404ff, 0x000000f0    ; 0c814: v_and_b32_e32 v2, 0xf0, v2
    dd 0xbf870091    ; 0c81c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0c820: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0x50040402    ; 0c82c: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0c830: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0c834: s_clause 0x2
    dd 0xee07407c, 0x03000000, 0xffffc002    ; 0c838: global_store_b128 v[2:3], v[6:9], off offset:-64
    dd 0xee07407c, 0x05000000, 0x00000002    ; 0c844: global_store_b128 v[2:3], v[10:13], off
    dd 0xee07407c, 0x05000000, 0x00004002    ; 0c850: global_store_b128 v[2:3], v[10:13], off offset:64
    dd 0xbfc50000    ; 0c85c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c860: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040490    ; 0c864: v_add_nc_u64_e32 v[2:3], 16, v[2:3]
    dd 0x4a222284    ; 0c868: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0c86c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0c870: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c0e0e6a    ; 0c874: s_or_b32 s14, vcc_lo, s14
    dd 0x917e0e7e    ; 0c878: s_and_not1_b32 exec_lo, exec_lo, s14
    dd 0xbfa6ffec    ; 0c87c: s_cbranch_execnz 65516
    dd 0xbfa0ff45    ; 0c880: s_branch 65349
    dd 0xbfc60000    ; 0c884: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0c888: s_barrier_signal -1
    dd 0xbfc00002    ; 0c88c: s_wait_loadcnt 0x2
    dd 0xbf88ff83    ; 0c890: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf548084, 0x00000004, 0x00000002    ; 0c894: v_dual_lshrrev_b32 v2, 4, v0 :: v_dual_mov_b32 v0, s4
    dd 0x7e020205    ; 0c8a0: v_mov_b32_e32 v1, s5
    dd 0xbf94ffff    ; 0c8a4: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0c8a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0c8ac: ds_load_u16 v1, v1
    dd 0xd8f00000, 0x00000000    ; 0c8b4: ds_load_u16 v0, v0
    dd 0xbfc60000    ; 0c8bc: s_wait_dscnt 0x0
    dd 0x4a100101    ; 0c8c0: v_add_nc_u32_e32 v8, v1, v0
    dd 0xbe82007e    ; 0c8c4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0c8c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d921102    ; 0c8cc: v_cmpx_lt_u32_e32 v2, v8
    dd 0xbfa50052    ; 0c8d0: s_cbranch_execz 82
    dd 0x7c946480    ; 0c8d4: v_cmp_eq_u32_e32 vcc_lo, 0, v50
    dd 0xca220080, 0x03046482    ; 0c8d8: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v4, 2, v50
    dd 0xbe830080    ; 0c8e0: s_mov_b32 s3, 0
    dd 0xbf870001    ; 0c8e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0a0303    ; 0c8e8: v_mov_b32_e32 v5, v3
    dd 0xbfa0001b    ; 0c8ec: s_branch 27
    dd 0x8c7e017e    ; 0c8f0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 0c8f4: s_wait_dscnt 0x0
    dd 0xd72c000b, 0x0202160c    ; 0c8f8: v_mul_lo_u32 v11, s12, v11
    dd 0xbf88ff83    ; 0c900: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 0c904: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50000906    ; 0c908: v_add_nc_u64_e32 v[0:1], v[6:7], v[4:5]
    dd 0x4a040490    ; 0c90c: v_add_nc_u32_e32 v2, 16, v2
    dd 0xbf881f9f    ; 0c910: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 0c914: s_clause 0x1
    dd 0xee06807c, 0x05000000, 0x00005000    ; 0c918: global_store_b32 v[0:1], v10, off offset:80
    dd 0xee06807c, 0x04800000, 0x00009000    ; 0c924: global_store_b32 v[0:1], v9, off offset:144
    dd 0xd44e0001, 0x02021102    ; 0c930: v_cmp_ge_u32_e64 s1, v2, v8
    dd 0x320c1691    ; 0c938: v_lshrrev_b32_e32 v6, 17, v11
    dd 0x8c030301    ; 0c93c: s_or_b32 s3, s1, s3
    dd 0xbf880f9f    ; 0c940: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001000    ; 0c944: global_store_b32 v[0:1], v6, off offset:16
    dd 0xbfc50000    ; 0c950: s_wait_xcnt 0x0
    dd 0x917e037e    ; 0c954: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa50030    ; 0c958: s_cbranch_execz 48
    dd 0xbf88ff83    ; 0c95c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0006, 0x02013902    ; 0c960: v_mul_lo_u32 v6, v2, 28
    dd 0xca220080, 0x0a060482    ; 0c968: v_dual_mov_b32 v10, 0 :: v_dual_lshlrev_b32 v7, 2, v2
    dd 0x7e120280    ; 0c970: v_mov_b32_e32 v9, 0
    dd 0xbf881f9f    ; 0c974: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d8dd00, 0x00000007    ; 0c978: ds_load_b32 v0, v7 offset:56576
    dd 0xbfc60000    ; 0c980: s_wait_dscnt 0x0
    dd 0x32020098    ; 0c984: v_lshrrev_b32_e32 v1, 24, v0
    dd 0xbf870091    ; 0c988: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4490001, 0x02020332    ; 0c98c: v_cmp_lt_u32_e64 s1, v50, v1
    dd 0xd501000b, 0x00066480    ; 0c994: v_cndmask_b32_e64 v11, 0, v50, s1
    dd 0xbf870091    ; 0c99c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30161681    ; 0c9a0: v_lshlrev_b32_e32 v11, 1, v11
    dd 0xd6550006, 0x042e0d07    ; 0c9a4: v_add3_u32 v6, v7, v6, v11
    dd 0xbf880f9f    ; 0c9ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0a400, 0x0b000006    ; 0c9b0: ds_load_u16 v11, v6 offset:41984
    dd 0xbe842001    ; 0c9b8: s_and_saveexec_b32 s4, s1
    dd 0xbfa50007    ; 0c9bc: s_cbranch_execz 7
    dd 0xbfc60000    ; 0c9c0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0c9c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca22010b, 0x09061682    ; 0c9c8: v_dual_mov_b32 v9, v11 :: v_dual_lshlrev_b32 v6, 2, v11
    dd 0xbf880f9f    ; 0c9d0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8e420, 0x0a000006    ; 0c9d4: ds_load_b32 v10, v6 offset:58400
    dd 0x8c7e047e    ; 0c9dc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0c9e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0006, 0x0179ff02, 0x000000d0    ; 0c9e4: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, s[94:95]
    dd 0xbe81206a    ; 0c9f0: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5ffbe    ; 0c9f4: s_cbranch_execz 65470
    dd 0x360000ff, 0x00000fff    ; 0c9f8: v_and_b32_e32 v0, 0xfff, v0
    dd 0xbf880f9f    ; 0ca00: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000006    ; 0ca04: global_store_b128 v[6:7], v[0:3], off
    dd 0xbfa0ffb7    ; 0ca10: s_branch 65463
    dd 0x8c7e017e    ; 0ca14: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa00001    ; 0ca18: s_branch 1
    dd 0x8c7e027e    ; 0ca1c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe812000    ; 0ca20: s_and_saveexec_b32 s1, s0
    dd 0xbfa50006    ; 0ca24: s_cbranch_execz 6
    dd 0xbf88ff83    ; 0ca28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000280    ; 0ca2c: v_mov_b32_e32 v0, 0
    dd 0xbf880f9f    ; 0ca30: s_wait_alu depctr_va_vdst(0)
    dd 0xee068058, 0x00080000, 0x00000000    ; 0ca34: global_store_b32 v0, v0, s[88:89] scope:SCOPE_DEV
    dd 0xbfb60003    ; 0ca40: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0ca44: s_endpgm
    dd 0xbf870091    ; 0ca48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0ca4c: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0ca58: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0ca64: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0ca68: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0ca74: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0ca78: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ca80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0ca84: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0ca88: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0ca90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0ca94: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0ca98: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0ca9c: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0caa4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0caa8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0caac: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cab0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cab4: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cabc: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cac0: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cac8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cacc: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0cad4: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0cad8: s_ctz_i32_b32 s13, s13
    dd 0x98230d0f    ; 0cadc: s_cselect_b32 s35, s15, s13
    dd 0xbfa0e69a    ; 0cae0: s_branch 59034
    dd 0xbf870091    ; 0cae4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0cae8: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0caf4: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cafc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cb00: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0cb04: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cb10: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0cb14: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cb20: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0cb24: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cb2c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cb30: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cb34: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cb38: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0cb40: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cb44: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0cb48: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cb4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0cb50: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0cb54: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cb58: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cb60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cb64: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cb68: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cb6c: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cb70: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e6df    ; 0cb74: s_branch 59103
    dd 0xbf870091    ; 0cb78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0cb7c: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0cb88: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cb90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cb94: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0cb98: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cba0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cba4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0cba8: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cbb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cbb4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0cbb8: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cbc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0cbc4: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0cbc8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0cbcc: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0cbd4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cbd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0cbdc: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cbe0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cbe4: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cbec: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cbf0: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cbf8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cbfc: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0cc04: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0cc08: s_ctz_i32_b32 s13, s13
    dd 0x98270d0f    ; 0cc0c: s_cselect_b32 s39, s15, s13
    dd 0xbfa0e7ed    ; 0cc10: s_branch 59373
    dd 0xbf870091    ; 0cc14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0cc18: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0cc24: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cc30: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0cc34: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cc40: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0cc44: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cc4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cc50: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0cc54: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cc5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cc60: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cc64: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cc68: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0cc70: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cc74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0cc78: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cc7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0cc80: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0cc84: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cc88: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cc90: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cc94: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cc98: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cc9c: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cca0: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e831    ; 0cca4: s_branch 59441
    dd 0xbf870091    ; 0cca8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0ccac: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0ccb8: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ccc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0ccc4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0ccc8: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ccd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0ccd4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0ccd8: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cce0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cce4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0cce8: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0ccf0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0ccf4: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0ccf8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0ccfc: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0cd04: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cd08: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0cd0c: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cd10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cd14: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cd1c: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cd20: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cd28: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cd2c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0cd34: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0cd38: s_ctz_i32_b32 s13, s13
    dd 0x982d0d0f    ; 0cd3c: s_cselect_b32 s45, s15, s13
    dd 0xbfa0e93f    ; 0cd40: s_branch 59711
    dd 0xbf870091    ; 0cd44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0cd48: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0cd54: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cd60: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0cd64: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cd70: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0cd74: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cd7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cd80: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0cd84: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cd8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cd90: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cd94: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cd98: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0cda0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cda4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0cda8: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cdac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0cdb0: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0cdb4: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cdb8: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cdc0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cdc4: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cdc8: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cdcc: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cdd0: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e983    ; 0cdd4: s_branch 59779
    dd 0xbf870091    ; 0cdd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0cddc: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0cde8: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cdf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cdf4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0cdf8: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ce00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0ce04: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0ce08: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ce10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0ce14: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0ce18: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0ce20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0ce24: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0ce28: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0ce2c: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0ce34: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ce38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0ce3c: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0ce40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0ce44: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0ce4c: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0ce50: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0ce58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0ce5c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0ce64: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0ce68: s_ctz_i32_b32 s13, s13
    dd 0x98310d0f    ; 0ce6c: s_cselect_b32 s49, s15, s13
    dd 0xbfa0ea91    ; 0ce70: s_branch 60049
    dd 0xbf870091    ; 0ce74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e50ff, 0x7fffffff    ; 0ce78: v_cndmask_b32_e64 v59, 0x7fffffff, v40, s23
    dd 0x7e7802fa, 0xff01613b    ; 0ce84: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ce8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ce90: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0ce94: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ce9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cea0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0cea4: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0ceac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0ceb0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0ceb4: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cebc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cec0: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cec4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cec8: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0ced0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ced4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0ced8: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0cedc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c947728    ; 0cee0: v_cmp_eq_u32_e32 vcc_lo, v40, v59
    dd 0x8b026a17    ; 0cee4: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0cee8: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0cef0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0cef4: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0cef8: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0cefc: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0cf00: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ead5    ; 0cf04: s_branch 60117
    dd 0xbf870091    ; 0cf08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0cf0c: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0cf18: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cf20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cf24: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0cf28: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cf30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cf34: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0cf38: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cf40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0cf44: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0cf48: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cf50: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0cf54: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0cf58: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0cf5c: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0cf64: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cf68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0cf6c: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0cf70: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0cf74: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0cf7c: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0cf80: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0cf88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0cf8c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0cf94: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0cf98: s_ctz_i32_b32 s13, s13
    dd 0x98350d0f    ; 0cf9c: s_cselect_b32 s53, s15, s13
    dd 0xbfa0ebe6    ; 0cfa0: s_branch 60390
    dd 0xbf870091    ; 0cfa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0cfa8: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0cfb4: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cfbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cfc0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0cfc4: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cfcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cfd0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0cfd4: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0cfdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0cfe0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0cfe4: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0cfec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0cff0: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0cff4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0cff8: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0d000: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d004: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0d008: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0d00c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0d010: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0d014: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0d018: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0d020: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0d024: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0d028: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0d02c: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0d030: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ec2a    ; 0d034: s_branch 60458
    dd 0xbf870091    ; 0d038: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010029, 0x000e50ff, 0x7fffffff    ; 0d03c: v_cndmask_b32_e64 v41, 0x7fffffff, v40, s3
    dd 0x7e5402fa, 0xff016129    ; 0d048: v_mov_b32_dpp v42, v41 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d050: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0d054: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016229    ; 0d058: v_mov_b32_dpp v42, v41 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d060: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0d064: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016429    ; 0d068: v_mov_b32_dpp v42, v41 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d070: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0d074: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016829    ; 0d078: v_mov_b32_dpp v42, v41 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d080: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22525529    ; 0d084: v_min_i32_e32 v41, v41, v42
    dd 0xbf880f9f    ; 0d088: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x2a002936    ; 0d08c: ds_bpermute_b32 v42, v54, v41
    dd 0xbfc60000    ; 0d094: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d098: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22525529    ; 0d09c: v_min_i32_e32 v41, v41, v42
    dd 0xbf8704a1    ; 0d0a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0004, 0x02025328    ; 0d0a4: v_cmp_eq_u32_e64 s4, v40, v41
    dd 0x8b030403    ; 0d0ac: s_and_b32 s3, s3, s4
    dd 0xd5010029, 0x000d0280    ; 0d0b0: v_cndmask_b32_e64 v41, 0, 1, s3
    dd 0xbf8704b1    ; 0d0b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02025280    ; 0d0bc: v_cmp_ne_u32_e64 s3, 0, v41
    dd 0xbf068003    ; 0d0c4: s_cmp_eq_u32 s3, 0
    dd 0xbe830803    ; 0d0c8: s_ctz_i32_b32 s3, s3
    dd 0x98360305    ; 0d0cc: s_cselect_b32 s54, s5, s3
    dd 0xbfa0ed38    ; 0d0d0: s_branch 60728
    dd 0xbf870091    ; 0d0d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000f, 0x005e1cff, 0x7fffffff    ; 0d0d8: v_cndmask_b32_e64 v15, 0x7fffffff, v14, s23
    dd 0x7e2002fa, 0xff01610f    ; 0d0e4: v_mov_b32_dpp v16, v15 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d0ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0d0f0: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01620f    ; 0d0f4: v_mov_b32_dpp v16, v15 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d0fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0d100: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01640f    ; 0d104: v_mov_b32_dpp v16, v15 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d10c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0d110: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01680f    ; 0d114: v_mov_b32_dpp v16, v15 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d11c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x221e210f    ; 0d120: v_min_i32_e32 v15, v15, v16
    dd 0xbf880f9f    ; 0d124: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x10000f36    ; 0d128: ds_bpermute_b32 v16, v54, v15
    dd 0xbfc60000    ; 0d130: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d134: s_wait_alu depctr_vm_vsrc(0)
    dd 0x221e210f    ; 0d138: v_min_i32_e32 v15, v15, v16
    dd 0xbf8704a1    ; 0d13c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0006, 0x02021f0e    ; 0d140: v_cmp_eq_u32_e64 s6, v14, v15
    dd 0x8b060617    ; 0d148: s_and_b32 s6, s23, s6
    dd 0xd501000f, 0x00190280    ; 0d14c: v_cndmask_b32_e64 v15, 0, 1, s6
    dd 0xbf8704b1    ; 0d154: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0006, 0x02021e80    ; 0d158: v_cmp_ne_u32_e64 s6, 0, v15
    dd 0xbf068006    ; 0d160: s_cmp_eq_u32 s6, 0
    dd 0xbe860806    ; 0d164: s_ctz_i32_b32 s6, s6
    dd 0x98140616    ; 0d168: s_cselect_b32 s20, s22, s6
    dd 0xbfa0ed79    ; 0d16c: s_branch 60793
    dd 0xbf880f9f    ; 0d170: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 0d174: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0d180: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0d184: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0d190: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0d194: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 0d198: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 0d19c: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 0d1a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36060684    ; 0d1a8: v_and_b32_e32 v3, 4, v3
    dd 0xd60b0003, 0x040d190a    ; 0d1ac: v_mad_u32_u24 v3, v10, 12, v3
    dd 0xbf880f9f    ; 0d1b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 0d1b8: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e067e    ; 0d1c0: s_or_b32 exec_lo, exec_lo, s6
    dd 0x8b020102    ; 0d1c4: s_and_b32 s2, s2, s1
    dd 0xbe810080    ; 0d1c8: s_mov_b32 s1, 0
    dd 0xbe862002    ; 0d1cc: s_and_saveexec_b32 s6, s2
    dd 0xbf870009    ; 0d1d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02067e    ; 0d1d4: s_xor_b32 s2, exec_lo, s6
    dd 0xbfa5004e    ; 0d1d8: s_cbranch_execz 78
    dd 0xbf88ff83    ; 0d1dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050734    ; 0d1e0: v_mad_u32_u24 v2, v52, 3, v1
    dd 0x7e060280    ; 0d1e8: v_mov_b32_e32 v3, 0
    dd 0xa006800c    ; 0d1ec: s_add_f32 s6, s12, 0
    dd 0x8b012a7e    ; 0d1f0: s_and_b32 s1, exec_lo, s42
    dd 0xbf870112    ; 0d1f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 0d1f8: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080404    ; 0d1fc: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0041006    ; 0d200: s_add_f32 s4, s6, s16
    dd 0xbf881f9f    ; 0d204: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 0d208: ds_store_b32 v10, v8 offset:29696
    dd 0xa0030304    ; 0d210: s_add_f32 s3, s4, s3
    dd 0x3e080882    ; 0d214: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0d218: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa003ff03, 0x1e3ce508    ; 0d21c: s_add_f32 s3, s3, 0x1e3ce508
    dd 0x500c085a    ; 0d224: v_add_nc_u64_e32 v[6:7], s[90:91], v[4:5]
    dd 0x5008085c    ; 0d228: v_add_nc_u64_e32 v[4:5], s[92:93], v[4:5]
    dd 0xbf870129    ; 0d22c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x04240603    ; 0d230: v_div_scale_f32 v3, null, s3, s3, v9
    dd 0xd6fc6a0b, 0x04240709    ; 0d238: v_div_scale_f32 v11, vcc_lo, v9, s3, v9
    dd 0x7e1a5503    ; 0d240: v_rcp_f32_e32 v13, v3
    dd 0x7e000000    ; 0d244: v_nop
    dd 0xbf870095    ; 0d248: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x23ca1b03    ; 0d24c: v_fma_f32 v14, -v3, v13, 1.0
    dd 0x561a1b0e    ; 0d254: v_fmac_f32_e32 v13, v14, v13
    dd 0xbf870091    ; 0d258: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101c1b0b    ; 0d25c: v_mul_f32_e32 v14, v11, v13
    dd 0xd613000f, 0x242e1d03    ; 0d260: v_fma_f32 v15, -v3, v14, v11
    dd 0xbf870091    ; 0d268: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1b0f    ; 0d26c: v_fmac_f32_e32 v14, v15, v13
    dd 0xd6130003, 0x242e1d03    ; 0d270: v_fma_f32 v3, -v3, v14, v11
    dd 0xbf870091    ; 0d278: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x043a1b03    ; 0d27c: v_div_fmas_f32 v3, v3, v13, v14
    dd 0xd6270003, 0x04240703    ; 0d284: v_div_fixup_f32 v3, v3, s3, v9
    dd 0xbf870001    ; 0d28c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060667    ; 0d290: v_mul_f32_e32 v3, s103, v3
    dd 0xbeea0001    ; 0d294: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 0d298: s_cbranch_vccz 21
    dd 0xbe81007e    ; 0d29c: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0d2a0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 0d2a4: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0d2b0: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0d2bc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0d2c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 0d2c4: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 0d2cc: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0xbf881f9f    ; 0d2d4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 0d2d8: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 0d2e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0d2e4: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 0d2ec: s_branch 9
    dd 0xbe81007e    ; 0d2f0: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0d2f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 0d2f8: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0d304: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0d308: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0d314: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0d318: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0d31c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b187e01    ; 0d320: s_and_b32 s24, s1, exec_lo
    dd 0x8c7e0a7e    ; 0d324: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e3a6    ; 0d328: s_branch 58278
    dd 0xbf870091    ; 0d32c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0d330: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0d33c: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d344: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d348: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0d34c: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d354: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d358: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0d35c: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d364: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d368: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0d36c: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d374: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d378: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0d37c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0d380: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0d388: s_wait_dscnt 0x0
    dd 0x22323519    ; 0d38c: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0d390: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0d398: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d39c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0d3a0: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0d3a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0d3ac: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0d3b4: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d3b8: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d3bc: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f944    ; 0d3c0: s_branch 63812
    dd 0xbf870091    ; 0d3c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0d3c8: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0d3d4: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d3dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d3e0: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0d3e4: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d3ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d3f0: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0d3f4: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d3fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d400: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0d404: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d40c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d410: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0d414: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0d418: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0d420: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0d424: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0d428: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0d430: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d434: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0d438: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0d440: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0d444: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0d44c: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d450: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d454: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f962    ; 0d458: s_branch 63842
    dd 0xbf870091    ; 0d45c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0d460: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0d46c: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d474: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d478: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0d47c: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d484: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d488: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0d48c: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d494: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d498: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0d49c: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d4a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0d4a8: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0d4ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0d4b0: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0d4b8: s_wait_dscnt 0x0
    dd 0x22323519    ; 0d4bc: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0d4c0: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0d4c8: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d4cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0d4d0: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0d4d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0d4dc: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0d4e4: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d4e8: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d4ec: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9ac    ; 0d4f0: s_branch 63916
    dd 0xbf870091    ; 0d4f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0d4f8: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0d504: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d50c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d510: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0d514: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d51c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d520: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0d524: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d52c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d530: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0d534: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d53c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0d540: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0d544: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0d548: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0d550: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0d554: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0d558: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0d560: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0d564: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0d568: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0d570: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0d574: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0d57c: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0d580: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0d584: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9c9    ; 0d588: s_branch 63945
    dd 0xbf870091    ; 0d58c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000b, 0x001214ff, 0x7fffffff    ; 0d590: v_cndmask_b32_e64 v11, 0x7fffffff, v10, s4
    dd 0x7e2602fa, 0xff01610b    ; 0d59c: v_mov_b32_dpp v19, v11 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d5a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d5a8: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01620b    ; 0d5ac: v_mov_b32_dpp v19, v11 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d5b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d5b8: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01640b    ; 0d5bc: v_mov_b32_dpp v19, v11 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d5c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d5c8: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01680b    ; 0d5cc: v_mov_b32_dpp v19, v11 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d5d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0d5d8: v_min_i32_e32 v11, v11, v19
    dd 0xbf880f9f    ; 0d5dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x13000b0d    ; 0d5e0: ds_bpermute_b32 v19, v13, v11
    dd 0xbfc60000    ; 0d5e8: s_wait_dscnt 0x0
    dd 0x2216270b    ; 0d5ec: v_min_i32_e32 v11, v11, v19
    dd 0xd44a0006, 0x0202170a    ; 0d5f0: v_cmp_eq_u32_e64 s6, v10, v11
    dd 0x8b040604    ; 0d5f8: s_and_b32 s4, s4, s6
    dd 0xbf88ff83    ; 0d5fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501000b, 0x00110280    ; 0d600: v_cndmask_b32_e64 v11, 0, 1, s4
    dd 0xbf8704b1    ; 0d608: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0004, 0x02021680    ; 0d60c: v_cmp_ne_u32_e64 s4, 0, v11
    dd 0xbf068004    ; 0d614: s_cmp_eq_u32 s4, 0
    dd 0xbe840804    ; 0d618: s_ctz_i32_b32 s4, s4
    dd 0x98080407    ; 0d61c: s_cselect_b32 s8, s7, s4
    dd 0xbfa0fa12    ; 0d620: s_branch 64018
    dd 0xbf870091    ; 0d624: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010007, 0x001e0cff, 0x7fffffff    ; 0d628: v_cndmask_b32_e64 v7, 0x7fffffff, v6, s7
    dd 0x7e1002fa, 0xff016107    ; 0d634: v_mov_b32_dpp v8, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d63c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d640: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016207    ; 0d644: v_mov_b32_dpp v8, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d64c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d650: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016407    ; 0d654: v_mov_b32_dpp v8, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d65c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d660: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016807    ; 0d664: v_mov_b32_dpp v8, v7 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0d66c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0d670: v_min_i32_e32 v7, v7, v8
    dd 0xbf880f9f    ; 0d674: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800070d    ; 0d678: ds_bpermute_b32 v8, v13, v7
    dd 0xbfc60000    ; 0d680: s_wait_dscnt 0x0
    dd 0x220e1107    ; 0d684: v_min_i32_e32 v7, v7, v8
    dd 0xd44a0002, 0x02020f06    ; 0d688: v_cmp_eq_u32_e64 s2, v6, v7
    dd 0x8b020207    ; 0d690: s_and_b32 s2, s7, s2
    dd 0xbf88ff83    ; 0d694: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010007, 0x00090280    ; 0d698: v_cndmask_b32_e64 v7, 0, 1, s2
    dd 0xbf8704b1    ; 0d6a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0002, 0x02020e80    ; 0d6a4: v_cmp_ne_u32_e64 s2, 0, v7
    dd 0xbf068002    ; 0d6ac: s_cmp_eq_u32 s2, 0
    dd 0xbe820802    ; 0d6b0: s_ctz_i32_b32 s2, s2
    dd 0x98150205    ; 0d6b4: s_cselect_b32 s21, s5, s2
    dd 0xbfa0fa15    ; 0d6b8: s_branch 64021
