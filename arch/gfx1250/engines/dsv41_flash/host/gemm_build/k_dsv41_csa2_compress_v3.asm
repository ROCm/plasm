; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; KV compression. Arguments of k_dsv41_csa2_compress.
; LDS 16 B, kernarg 128 B, code 6112 B.
bits 64

    db 0x10, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x80, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x03, 0x00, 0x00
    db 0x02, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xf4104700, 0xf8000068    ; 00024: s_load_b128 s[28:31], s[0:1], 0x68 nv
    dd 0x8b028f72    ; 0002c: s_and_b32 s2, ttmp6, 15
    dd 0x9303ff72, 0x0004000c    ; 00030: s_bfe_u32 s3, ttmp6, 0x4000c
    dd 0xb884199c    ; 00038: s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x81038103    ; 0003c: s_add_co_i32 s3, s3, 1
    dd 0xbf870499    ; 00040: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96030375    ; 00044: s_mul_i32 s3, ttmp9, s3
    dd 0x81020302    ; 00048: s_add_co_i32 s2, s2, s3
    dd 0xbf068004    ; 0004c: s_cmp_eq_u32 s4, 0
    dd 0x98260275    ; 00050: s_cselect_b32 s38, ttmp9, s2
    dd 0xbfc70000    ; 00054: s_wait_kmcnt 0x0
    dd 0x81021c1d    ; 00058: s_add_co_i32 s2, s29, s28
    dd 0xbf870009    ; 0005c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf090226    ; 00060: s_cmp_ge_u32 s38, s2
    dd 0xbfa205dd    ; 00064: s_cbranch_scc1 1501
    dd 0xbf850003    ; 00068: s_clause 0x3
    dd 0xf4100840, 0xf8000078    ; 0006c: s_load_b32 s33, s[0:1], 0x78 nv
    dd 0xf4108100, 0xf8000000    ; 00074: s_load_b512 s[4:19], s[0:1], 0x0 nv
    dd 0xf4102880, 0xf8000060    ; 0007c: s_load_b64 s[34:35], s[0:1], 0x60 nv
    dd 0xf4106500, 0xf8000040    ; 00084: s_load_b256 s[20:27], s[0:1], 0x40 nv
    dd 0x3620009f    ; 0008c: v_and_b32_e32 v16, 31, v0
    dd 0x7e3a0500    ; 00090: v_readfirstlane_b32 s29, v0
    dd 0x8b24ff1d, 0x00000060    ; 00094: s_and_b32 s36, s29, 0x60
    dd 0xbf0a1c26    ; 0009c: s_cmp_lt_u32 s38, s28
    dd 0xbfa10075    ; 000a0: s_cbranch_scc0 117
    dd 0xbea50080    ; 000a4: s_mov_b32 s37, 0
    dd 0xbfc70000    ; 000a8: s_wait_kmcnt 0x0
    dd 0x840c8124    ; 000ac: s_lshl_b32 s12, s36, 1
    dd 0xbea70025    ; 000b0: s_mov_b32 s39, s37
    dd 0xbe8d0025    ; 000b4: s_mov_b32 s13, s37
    dd 0x84808426    ; 000b8: s_lshl_b64 s[0:1], s[38:39], 4
    dd 0xa9820c10    ; 000bc: s_add_nc_u64 s[2:3], s[16:17], s[12:13]
    dd 0xbf08bf1d    ; 000c0: s_cmp_gt_u32 s29, 63
    dd 0xbf881f9f    ; 000c4: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 000c8: s_clause 0x3
    dd 0xee048002, 0x00010003, 0x00000010    ; 000cc: global_load_u16 v3, v16, s[2:3] scale_offset
    dd 0xee048002, 0x0001000b, 0x00010010    ; 000d8: global_load_u16 v11, v16, s[2:3] offset:256 scale_offset
    dd 0xee048002, 0x00010009, 0x00020010    ; 000e4: global_load_u16 v9, v16, s[2:3] offset:512 scale_offset
    dd 0xee048002, 0x00010001, 0x00030010    ; 000f0: global_load_u16 v1, v16, s[2:3] offset:768 scale_offset
    dd 0xa98e0014    ; 000fc: s_add_nc_u64 s[14:15], s[20:21], s[0:1]
    dd 0x981080c1    ; 00100: s_cselect_b32 s16, -1, 0
    dd 0xf4002007, 0xf8000000    ; 00104: s_load_b64 s[0:1], s[14:15], 0x0
    dd 0x7e220280    ; 0010c: v_mov_b32_e32 v17, 0
    dd 0xbf0ac01d    ; 00110: s_cmp_lt_u32 s29, 64
    dd 0xbf870001    ; 00114: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca100111, 0x0e0e0111    ; 00118: v_dual_mov_b32 v14, v17 :: v_dual_mov_b32 v15, v17
    dd 0xbfa20012    ; 00120: s_cbranch_scc1 18
    dd 0xf4000087, 0xf8000008    ; 00124: s_load_b32 s2, s[14:15], 0x8
    dd 0x818dc024    ; 0012c: s_sub_co_i32 s13, s36, 64
    dd 0xbe830025    ; 00130: s_mov_b32 s3, s37
    dd 0xd6570004, 0x00353d00    ; 00134: v_and_or_b32 v4, v0, 30, s13
    dd 0xbf8704b1    ; 0013c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x340a089f    ; 00140: v_ashrrev_i32_e32 v5, 31, v4
    dd 0xbfc70000    ; 00144: s_wait_kmcnt 0x0
    dd 0x84828802    ; 00148: s_lshl_b64 s[2:3], s[2:3], 8
    dd 0xa9820212    ; 0014c: s_add_nc_u64 s[2:3], s[18:19], s[2:3]
    dd 0xbf870481    ; 00150: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6520004, 0x00090504    ; 00154: v_lshl_add_u64 v[4:5], v[4:5], 2, s[2:3]
    dd 0xbf880f9f    ; 0015c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05407c, 0x0000000e, 0x00000004    ; 00160: global_load_b64 v[14:15], v[4:5], off
    dd 0xbf07821e    ; 0016c: s_cmp_lg_u32 s30, 2
    dd 0xbfa20084    ; 00170: s_cbranch_scc1 132
    dd 0xbfc70000    ; 00174: s_wait_kmcnt 0x0
    dd 0x86029f00    ; 00178: s_ashr_i32 s2, s0, 31
    dd 0xbe830080    ; 0017c: s_mov_b32 s3, 0
    dd 0x8d020002    ; 00180: s_xor_b32 s2, s2, s0
    dd 0xbf870499    ; 00184: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828902    ; 00188: s_lshl_b64 s[2:3], s[2:3], 9
    dd 0x8c822402    ; 0018c: s_or_b64 s[2:3], s[2:3], s[36:37]
    dd 0xbf02c100    ; 00190: s_cmp_gt_i32 s0, -1
    dd 0xbfa100f1    ; 00194: s_cbranch_scc0 241
    dd 0xbf06801f    ; 00198: s_cmp_eq_u32 s31, 0
    dd 0xbfa20148    ; 0019c: s_cbranch_scc1 328
    dd 0x84888102    ; 001a0: s_lshl_b64 s[8:9], s[2:3], 1
    dd 0xbf870009    ; 001a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9880804    ; 001a8: s_add_nc_u64 s[8:9], s[4:5], s[8:9]
    dd 0xee048008, 0x00010002, 0x00000010    ; 001ac: global_load_u16 v2, v16, s[8:9] scale_offset
    dd 0xbf88ff87    ; 001b8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf850002    ; 001bc: s_clause 0x2
    dd 0xee048008, 0x00010004, 0x00010010    ; 001c0: global_load_u16 v4, v16, s[8:9] offset:256 scale_offset
    dd 0xee048008, 0x00010006, 0x00020010    ; 001cc: global_load_u16 v6, v16, s[8:9] offset:512 scale_offset
    dd 0xee048008, 0x00010007, 0x00030010    ; 001d8: global_load_u16 v7, v16, s[8:9] offset:768 scale_offset
    dd 0xbfc00002    ; 001e4: s_wait_loadcnt 0x2
    dd 0xcf451090, 0x00020090, 0x05000412    ; 001e8: v_dual_lshlrev_b32 v18, 16, v2 :: v_dual_lshlrev_b32 v5, 16, v4
    dd 0xbfc00000    ; 001f4: s_wait_loadcnt 0x0
    dd 0xcf451090, 0x00060090, 0x07000702    ; 001f8: v_dual_lshlrev_b32 v2, 16, v6 :: v_dual_lshlrev_b32 v7, 16, v7
    dd 0xbf068021    ; 00204: s_cmp_eq_u32 s33, 0
    dd 0xbfa20140    ; 00208: s_cbranch_scc1 320
    dd 0x84828102    ; 0020c: s_lshl_b64 s[2:3], s[2:3], 1
    dd 0xbf870009    ; 00210: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9820206    ; 00214: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbf881f9f    ; 00218: s_wait_alu depctr_va_vdst(1)
    dd 0xee048002, 0x00010004, 0x00000010    ; 0021c: global_load_u16 v4, v16, s[2:3] scale_offset
    dd 0xbf880f9f    ; 00228: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0022c: s_clause 0x2
    dd 0xee048002, 0x00010006, 0x00010010    ; 00230: global_load_u16 v6, v16, s[2:3] offset:256 scale_offset
    dd 0xee048002, 0x00010008, 0x00020010    ; 0023c: global_load_u16 v8, v16, s[2:3] offset:512 scale_offset
    dd 0xee048002, 0x0001000a, 0x00030010    ; 00248: global_load_u16 v10, v16, s[2:3] offset:768 scale_offset
    dd 0xbfc00002    ; 00254: s_wait_loadcnt 0x2
    dd 0xcf451090, 0x00040090, 0x15000604    ; 00258: v_dual_lshlrev_b32 v4, 16, v4 :: v_dual_lshlrev_b32 v21, 16, v6
    dd 0xbfc00000    ; 00264: s_wait_loadcnt 0x0
    dd 0xcf451090, 0x00080090, 0x13000a06    ; 00268: v_dual_lshlrev_b32 v6, 16, v8 :: v_dual_lshlrev_b32 v19, 16, v10
    dd 0xbfa00138    ; 00274: s_branch 312
    dd 0x81821c26    ; 00278: s_sub_co_i32 s2, s38, s28
    dd 0xbe830080    ; 0027c: s_mov_b32 s3, 0
    dd 0xbf870009    ; 00280: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84808302    ; 00284: s_lshl_b64 s[0:1], s[2:3], 3
    dd 0xbfc70000    ; 00288: s_wait_kmcnt 0x0
    dd 0xa9880016    ; 0028c: s_add_nc_u64 s[8:9], s[22:23], s[0:1]
    dd 0xf4002004, 0xf8000000    ; 00290: s_load_b64 s[0:1], s[8:9], 0x0
    dd 0xbfc70000    ; 00298: s_wait_kmcnt 0x0
    dd 0xbe820000    ; 0029c: s_mov_b32 s2, s0
    dd 0xbf870499    ; 002a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828902    ; 002a4: s_lshl_b64 s[2:3], s[2:3], 9
    dd 0x8c022402    ; 002a8: s_or_b32 s2, s2, s36
    dd 0xbf06801f    ; 002ac: s_cmp_eq_u32 s31, 0
    dd 0xbfa2005b    ; 002b0: s_cbranch_scc1 91
    dd 0x84888102    ; 002b4: s_lshl_b64 s[8:9], s[2:3], 1
    dd 0xbf870009    ; 002b8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9840804    ; 002bc: s_add_nc_u64 s[4:5], s[4:5], s[8:9]
    dd 0xbf880f9f    ; 002c0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 002c4: s_clause 0x3
    dd 0xee048004, 0x00010000, 0x00000010    ; 002c8: global_load_u16 v0, v16, s[4:5] scale_offset
    dd 0xee048004, 0x00010001, 0x00010010    ; 002d4: global_load_u16 v1, v16, s[4:5] offset:256 scale_offset
    dd 0xee048004, 0x00010002, 0x00020010    ; 002e0: global_load_u16 v2, v16, s[4:5] offset:512 scale_offset
    dd 0xee048004, 0x00010003, 0x00030010    ; 002ec: global_load_u16 v3, v16, s[4:5] offset:768 scale_offset
    dd 0xbfc00002    ; 002f8: s_wait_loadcnt 0x2
    dd 0xcf451090, 0x00000090, 0x01000100    ; 002fc: v_dual_lshlrev_b32 v0, 16, v0 :: v_dual_lshlrev_b32 v1, 16, v1
    dd 0xbfc00000    ; 00308: s_wait_loadcnt 0x0
    dd 0xcf451090, 0x00020090, 0x03000302    ; 0030c: v_dual_lshlrev_b32 v2, 16, v2 :: v_dual_lshlrev_b32 v3, 16, v3
    dd 0xbf068021    ; 00318: s_cmp_eq_u32 s33, 0
    dd 0xbfa20053    ; 0031c: s_cbranch_scc1 83
    dd 0x84828102    ; 00320: s_lshl_b64 s[2:3], s[2:3], 1
    dd 0xbf870009    ; 00324: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9820206    ; 00328: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbf850003    ; 0032c: s_clause 0x3
    dd 0xee048002, 0x00010004, 0x00000010    ; 00330: global_load_u16 v4, v16, s[2:3] scale_offset
    dd 0xee048002, 0x00010005, 0x00010010    ; 0033c: global_load_u16 v5, v16, s[2:3] offset:256 scale_offset
    dd 0xee048002, 0x00010006, 0x00020010    ; 00348: global_load_u16 v6, v16, s[2:3] offset:512 scale_offset
    dd 0xee048002, 0x00010007, 0x00030010    ; 00354: global_load_u16 v7, v16, s[2:3] offset:768 scale_offset
    dd 0xbfc00002    ; 00360: s_wait_loadcnt 0x2
    dd 0xcf451090, 0x00040090, 0x05000504    ; 00364: v_dual_lshlrev_b32 v4, 16, v4 :: v_dual_lshlrev_b32 v5, 16, v5
    dd 0xbfc00000    ; 00370: s_wait_loadcnt 0x0
    dd 0xcf451090, 0x00060090, 0x07000706    ; 00374: v_dual_lshlrev_b32 v6, 16, v6 :: v_dual_lshlrev_b32 v7, 16, v7
    dd 0xbfa0004a    ; 00380: s_branch 74
    dd 0xbfc70000    ; 00384: s_wait_kmcnt 0x0
    dd 0x86019f00    ; 00388: s_ashr_i32 s1, s0, 31
    dd 0xbf870499    ; 0038c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84808900    ; 00390: s_lshl_b64 s[0:1], s[0:1], 9
    dd 0x8c802400    ; 00394: s_or_b64 s[0:1], s[0:1], s[36:37]
    dd 0xbf06801f    ; 00398: s_cmp_eq_u32 s31, 0
    dd 0xbfa2008e    ; 0039c: s_cbranch_scc1 142
    dd 0x84808100    ; 003a0: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xbf870009    ; 003a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9800004    ; 003a8: s_add_nc_u64 s[0:1], s[4:5], s[0:1]
    dd 0xee048000, 0x00010002, 0x00010010    ; 003ac: global_load_u16 v2, v16, s[0:1] offset:256 scale_offset
    dd 0xbf88ff87    ; 003b8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf850002    ; 003bc: s_clause 0x2
    dd 0xee048000, 0x00010004, 0x00000010    ; 003c0: global_load_u16 v4, v16, s[0:1] scale_offset
    dd 0xee048000, 0x00010005, 0x00020010    ; 003cc: global_load_u16 v5, v16, s[0:1] offset:512 scale_offset
    dd 0xee048000, 0x00010006, 0x00030010    ; 003d8: global_load_u16 v6, v16, s[0:1] offset:768 scale_offset
    dd 0xbfc00003    ; 003e4: s_wait_loadcnt 0x3
    dd 0x30180490    ; 003e8: v_lshlrev_b32_e32 v12, 16, v2
    dd 0xcc3d0002, 0x9a020502    ; 003ec: v_fma_mix_f32_bf16 v2, v2, v2, neg(0) op_sel_hi:[1,1,0]
    dd 0xbfc00001    ; 003f4: s_wait_loadcnt 0x1
    dd 0xcf451090, 0x00050090, 0x04000405    ; 003f8: v_dual_lshlrev_b32 v5, 16, v5 :: v_dual_lshlrev_b32 v4, 16, v4
    dd 0xbfc00000    ; 00404: s_wait_loadcnt 0x0
    dd 0x30100c90    ; 00408: v_lshlrev_b32_e32 v8, 16, v6
    dd 0xbf870092    ; 0040c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc284006, 0x1a020904    ; 00410: v_pk_mul_f32 v[6:7], v[4:5], v[4:5]
    dd 0x06040506    ; 00418: v_add_f32_e32 v2, v6, v2
    dd 0xbfa00257    ; 0041c: s_branch 599
    dd 0x84888202    ; 00420: s_lshl_b64 s[8:9], s[2:3], 2
    dd 0xbf870009    ; 00424: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9840804    ; 00428: s_add_nc_u64 s[4:5], s[4:5], s[8:9]
    dd 0xbf880f9f    ; 0042c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 00430: s_clause 0x3
    dd 0xee050004, 0x00010000, 0x00000010    ; 00434: global_load_b32 v0, v16, s[4:5] scale_offset
    dd 0xee050004, 0x00010001, 0x00020010    ; 00440: global_load_b32 v1, v16, s[4:5] offset:512 scale_offset
    dd 0xee050004, 0x00010002, 0x00040010    ; 0044c: global_load_b32 v2, v16, s[4:5] offset:1024 scale_offset
    dd 0xee050004, 0x00010003, 0x00060010    ; 00458: global_load_b32 v3, v16, s[4:5] offset:1536 scale_offset
    dd 0xbf068021    ; 00464: s_cmp_eq_u32 s33, 0
    dd 0xbfa1ffad    ; 00468: s_cbranch_scc0 65453
    dd 0x84828202    ; 0046c: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xbf870009    ; 00470: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9820206    ; 00474: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbf850003    ; 00478: s_clause 0x3
    dd 0xee050002, 0x00010004, 0x00000010    ; 0047c: global_load_b32 v4, v16, s[2:3] scale_offset
    dd 0xee050002, 0x00010005, 0x00020010    ; 00488: global_load_b32 v5, v16, s[2:3] offset:512 scale_offset
    dd 0xee050002, 0x00010006, 0x00040010    ; 00494: global_load_b32 v6, v16, s[2:3] offset:1024 scale_offset
    dd 0xee050002, 0x00010007, 0x00060010    ; 004a0: global_load_b32 v7, v16, s[2:3] offset:1536 scale_offset
    dd 0xbfc50000    ; 004ac: s_wait_xcnt 0x0
    dd 0xbe830080    ; 004b0: s_mov_b32 s3, 0
    dd 0x84048224    ; 004b4: s_lshl_b32 s4, s36, 2
    dd 0xbe820001    ; 004b8: s_mov_b32 s2, s1
    dd 0xbf870499    ; 004bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84808b02    ; 004c0: s_lshl_b64 s[0:1], s[2:3], 11
    dd 0x8c000400    ; 004c4: s_or_b32 s0, s0, s4
    dd 0xbf870009    ; 004c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa982000c    ; 004cc: s_add_nc_u64 s[2:3], s[12:13], s[0:1]
    dd 0xa980000e    ; 004d0: s_add_nc_u64 s[0:1], s[14:15], s[0:1]
    dd 0xbfc00007    ; 004d4: s_wait_loadcnt 0x7
    dd 0xbf881f9f    ; 004d8: s_wait_alu depctr_va_vdst(1)
    dd 0xee068002, 0x00010000, 0x00000010    ; 004dc: global_store_b32 v16, v0, s[2:3] scale_offset
    dd 0xbfc00003    ; 004e8: s_wait_loadcnt 0x3
    dd 0xbf850001    ; 004ec: s_clause 0x1
    dd 0xee068000, 0x02010000, 0x00000010    ; 004f0: global_store_b32 v16, v4, s[0:1] scale_offset
    dd 0xee068002, 0x00810000, 0x00020010    ; 004fc: global_store_b32 v16, v1, s[2:3] offset:512 scale_offset
    dd 0xbfc00002    ; 00508: s_wait_loadcnt 0x2
    dd 0xee068000, 0x02810000, 0x00020010    ; 0050c: global_store_b32 v16, v5, s[0:1] offset:512 scale_offset
    dd 0xbf880f9f    ; 00518: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01010000, 0x00040010    ; 0051c: global_store_b32 v16, v2, s[2:3] offset:1024 scale_offset
    dd 0xbfc00001    ; 00528: s_wait_loadcnt 0x1
    dd 0xbf850001    ; 0052c: s_clause 0x1
    dd 0xee068000, 0x03010000, 0x00040010    ; 00530: global_store_b32 v16, v6, s[0:1] offset:1024 scale_offset
    dd 0xee068002, 0x01810000, 0x00060010    ; 0053c: global_store_b32 v16, v3, s[2:3] offset:1536 scale_offset
    dd 0xbfc00000    ; 00548: s_wait_loadcnt 0x0
    dd 0xee068000, 0x03810000, 0x00060010    ; 0054c: global_store_b32 v16, v7, s[0:1] offset:1536 scale_offset
    dd 0xbfb00000    ; 00558: s_endpgm
    dd 0x84828202    ; 0055c: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xbf870009    ; 00560: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9880208    ; 00564: s_add_nc_u64 s[8:9], s[8:9], s[2:3]
    dd 0xa982020a    ; 00568: s_add_nc_u64 s[2:3], s[10:11], s[2:3]
    dd 0xee050008, 0x00010012, 0x00000010    ; 0056c: global_load_b32 v18, v16, s[8:9] scale_offset
    dd 0xbf88ff87    ; 00578: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf850006    ; 0057c: s_clause 0x6
    dd 0xee050008, 0x00010005, 0x00020010    ; 00580: global_load_b32 v5, v16, s[8:9] offset:512 scale_offset
    dd 0xee050008, 0x00010002, 0x00040010    ; 0058c: global_load_b32 v2, v16, s[8:9] offset:1024 scale_offset
    dd 0xee050008, 0x00010007, 0x00060010    ; 00598: global_load_b32 v7, v16, s[8:9] offset:1536 scale_offset
    dd 0xee050002, 0x00010004, 0x00000010    ; 005a4: global_load_b32 v4, v16, s[2:3] scale_offset
    dd 0xee050002, 0x00010015, 0x00020010    ; 005b0: global_load_b32 v21, v16, s[2:3] offset:512 scale_offset
    dd 0xee050002, 0x00010006, 0x00040010    ; 005bc: global_load_b32 v6, v16, s[2:3] offset:1024 scale_offset
    dd 0xee050002, 0x00010013, 0x00060010    ; 005c8: global_load_b32 v19, v16, s[2:3] offset:1536 scale_offset
    dd 0xbfa00060    ; 005d4: s_branch 96
    dd 0x84808200    ; 005d8: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xbf870009    ; 005dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9800004    ; 005e0: s_add_nc_u64 s[0:1], s[4:5], s[0:1]
    dd 0xee050000, 0x00010002, 0x00000010    ; 005e4: global_load_b32 v2, v16, s[0:1] scale_offset
    dd 0xbf88ff87    ; 005f0: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf850002    ; 005f4: s_clause 0x2
    dd 0xee050000, 0x00010004, 0x00020010    ; 005f8: global_load_b32 v4, v16, s[0:1] offset:512 scale_offset
    dd 0xee050000, 0x00010005, 0x00040010    ; 00604: global_load_b32 v5, v16, s[0:1] offset:1024 scale_offset
    dd 0xee050000, 0x00010006, 0x00060010    ; 00610: global_load_b32 v6, v16, s[0:1] offset:1536 scale_offset
    dd 0xbfc00003    ; 0061c: s_wait_loadcnt 0x3
    dd 0x320e0490    ; 00620: v_lshrrev_b32_e32 v7, 16, v2
    dd 0xbfc00002    ; 00624: s_wait_loadcnt 0x2
    dd 0xd6100008, 0x02052104    ; 00628: v_bfe_u32 v8, v4, 16, 1
    dd 0xbfc00001    ; 00630: s_wait_loadcnt 0x1
    dd 0x32140a90    ; 00634: v_lshrrev_b32_e32 v10, 16, v5
    dd 0xbfc00000    ; 00638: s_wait_loadcnt 0x0
    dd 0xd610000c, 0x02052106    ; 0063c: v_bfe_u32 v12, v6, 16, 1
    dd 0x360e0e81    ; 00644: v_and_b32_e32 v7, 1, v7
    dd 0xd6550004, 0x03fe1104, 0x00007fff    ; 00648: v_add3_u32 v4, v4, v8, 0x7fff
    dd 0x36101481    ; 00654: v_and_b32_e32 v8, 1, v10
    dd 0xbf870214    ; 00658: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550006, 0x03fe1906, 0x00007fff    ; 0065c: v_add3_u32 v6, v6, v12, 0x7fff
    dd 0xd6550002, 0x03fe0f02, 0x00007fff    ; 00668: v_add3_u32 v2, v2, v7, 0x7fff
    dd 0xbf8701d4    ; 00674: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x361808ff, 0xffff0000    ; 00678: v_and_b32_e32 v12, 0xffff0000, v4
    dd 0xcc3d180a, 0x9a020904    ; 00680: v_fma_mix_f32_bf16 v10, v4, v4, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd6550005, 0x03fe1105, 0x00007fff    ; 00688: v_add3_u32 v5, v5, v8, 0x7fff
    dd 0x36100cff, 0xffff0000    ; 00694: v_and_b32_e32 v8, 0xffff0000, v6
    dd 0x360804ff, 0xffff0000    ; 0069c: v_and_b32_e32 v4, 0xffff0000, v2
    dd 0x360a0aff, 0xffff0000    ; 006a4: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0xbf870091    ; 006ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc284006, 0x1a020904    ; 006b0: v_pk_mul_f32 v[6:7], v[4:5], v[4:5]
    dd 0x06041506    ; 006b8: v_add_f32_e32 v2, v6, v10
    dd 0xbfa001af    ; 006bc: s_branch 431
    dd 0x84888202    ; 006c0: s_lshl_b64 s[8:9], s[2:3], 2
    dd 0xbf870009    ; 006c4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9880804    ; 006c8: s_add_nc_u64 s[8:9], s[4:5], s[8:9]
    dd 0xee050008, 0x00010012, 0x00000010    ; 006cc: global_load_b32 v18, v16, s[8:9] scale_offset
    dd 0xbf88ff87    ; 006d8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf850002    ; 006dc: s_clause 0x2
    dd 0xee050008, 0x00010005, 0x00020010    ; 006e0: global_load_b32 v5, v16, s[8:9] offset:512 scale_offset
    dd 0xee050008, 0x00010002, 0x00040010    ; 006ec: global_load_b32 v2, v16, s[8:9] offset:1024 scale_offset
    dd 0xee050008, 0x00010007, 0x00060010    ; 006f8: global_load_b32 v7, v16, s[8:9] offset:1536 scale_offset
    dd 0xbf068021    ; 00704: s_cmp_eq_u32 s33, 0
    dd 0xbfa1fec0    ; 00708: s_cbranch_scc0 65216
    dd 0x84828202    ; 0070c: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xbf870009    ; 00710: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9820206    ; 00714: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbf881f9f    ; 00718: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 0071c: s_clause 0x1
    dd 0xee050002, 0x00010004, 0x00000010    ; 00720: global_load_b32 v4, v16, s[2:3] scale_offset
    dd 0xee050002, 0x00010015, 0x00020010    ; 0072c: global_load_b32 v21, v16, s[2:3] offset:512 scale_offset
    dd 0xbf880f9f    ; 00738: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0073c: s_clause 0x1
    dd 0xee050002, 0x00010006, 0x00040010    ; 00740: global_load_b32 v6, v16, s[2:3] offset:1024 scale_offset
    dd 0xee050002, 0x00010013, 0x00060010    ; 0074c: global_load_b32 v19, v16, s[2:3] offset:1536 scale_offset
    dd 0xbfc50000    ; 00758: s_wait_xcnt 0x0
    dd 0x86039f01    ; 0075c: s_ashr_i32 s3, s1, 31
    dd 0xbe820001    ; 00760: s_mov_b32 s2, s1
    dd 0xbf870499    ; 00764: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84808902    ; 00768: s_lshl_b64 s[0:1], s[2:3], 9
    dd 0x8c802400    ; 0076c: s_or_b64 s[0:1], s[0:1], s[36:37]
    dd 0xbf06801f    ; 00770: s_cmp_eq_u32 s31, 0
    dd 0xbfa20036    ; 00774: s_cbranch_scc1 54
    dd 0x84828100    ; 00778: s_lshl_b64 s[2:3], s[0:1], 1
    dd 0xbf870009    ; 0077c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9820204    ; 00780: s_add_nc_u64 s[2:3], s[4:5], s[2:3]
    dd 0xbf880f9f    ; 00784: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 00788: s_clause 0x3
    dd 0xee048002, 0x00010008, 0x00000010    ; 0078c: global_load_u16 v8, v16, s[2:3] scale_offset
    dd 0xee048002, 0x0001000a, 0x00010010    ; 00798: global_load_u16 v10, v16, s[2:3] offset:256 scale_offset
    dd 0xee048002, 0x0001000c, 0x00020010    ; 007a4: global_load_u16 v12, v16, s[2:3] offset:512 scale_offset
    dd 0xee048002, 0x00010016, 0x00030010    ; 007b0: global_load_u16 v22, v16, s[2:3] offset:768 scale_offset
    dd 0xbfc00002    ; 007bc: s_wait_loadcnt 0x2
    dd 0xcf451090, 0x00080090, 0x0d000a14    ; 007c0: v_dual_lshlrev_b32 v20, 16, v8 :: v_dual_lshlrev_b32 v13, 16, v10
    dd 0xbfc00000    ; 007cc: s_wait_loadcnt 0x0
    dd 0xcf451090, 0x000c0090, 0x16001608    ; 007d0: v_dual_lshlrev_b32 v8, 16, v12 :: v_dual_lshlrev_b32 v22, 16, v22
    dd 0xbf068021    ; 007dc: s_cmp_eq_u32 s33, 0
    dd 0xbfa2002f    ; 007e0: s_cbranch_scc1 47
    dd 0x84808100    ; 007e4: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xbf870009    ; 007e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9800006    ; 007ec: s_add_nc_u64 s[0:1], s[6:7], s[0:1]
    dd 0xbf881f9f    ; 007f0: s_wait_alu depctr_va_vdst(1)
    dd 0xee048000, 0x0001000a, 0x00000010    ; 007f4: global_load_u16 v10, v16, s[0:1] scale_offset
    dd 0xbf880f9f    ; 00800: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 00804: s_clause 0x2
    dd 0xee048000, 0x0001000c, 0x00010010    ; 00808: global_load_u16 v12, v16, s[0:1] offset:256 scale_offset
    dd 0xee048000, 0x00010017, 0x00020010    ; 00814: global_load_u16 v23, v16, s[0:1] offset:512 scale_offset
    dd 0xee048000, 0x00010019, 0x00030010    ; 00820: global_load_u16 v25, v16, s[0:1] offset:768 scale_offset
    dd 0xbfc00002    ; 0082c: s_wait_loadcnt 0x2
    dd 0xcf451090, 0x000a0090, 0x18000c0a    ; 00830: v_dual_lshlrev_b32 v10, 16, v10 :: v_dual_lshlrev_b32 v24, 16, v12
    dd 0xbfc00000    ; 0083c: s_wait_loadcnt 0x0
    dd 0xcf451090, 0x00170090, 0x1700190c    ; 00840: v_dual_lshlrev_b32 v12, 16, v23 :: v_dual_lshlrev_b32 v23, 16, v25
    dd 0xbfa00027    ; 0084c: s_branch 39
    dd 0x84828200    ; 00850: s_lshl_b64 s[2:3], s[0:1], 2
    dd 0xbf870009    ; 00854: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9820204    ; 00858: s_add_nc_u64 s[2:3], s[4:5], s[2:3]
    dd 0xbf850001    ; 0085c: s_clause 0x1
    dd 0xee050002, 0x00010014, 0x00000010    ; 00860: global_load_b32 v20, v16, s[2:3] scale_offset
    dd 0xee050002, 0x0001000d, 0x00020010    ; 0086c: global_load_b32 v13, v16, s[2:3] offset:512 scale_offset
    dd 0xbf880f9f    ; 00878: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0087c: s_clause 0x1
    dd 0xee050002, 0x00010008, 0x00040010    ; 00880: global_load_b32 v8, v16, s[2:3] offset:1024 scale_offset
    dd 0xee050002, 0x00010016, 0x00060010    ; 0088c: global_load_b32 v22, v16, s[2:3] offset:1536 scale_offset
    dd 0xbf068021    ; 00898: s_cmp_eq_u32 s33, 0
    dd 0xbfa1ffd1    ; 0089c: s_cbranch_scc0 65489
    dd 0x84808200    ; 008a0: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xbf870009    ; 008a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9800006    ; 008a8: s_add_nc_u64 s[0:1], s[6:7], s[0:1]
    dd 0xbf881f9f    ; 008ac: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 008b0: s_clause 0x1
    dd 0xee050000, 0x0001000a, 0x00000010    ; 008b4: global_load_b32 v10, v16, s[0:1] scale_offset
    dd 0xee050000, 0x00010018, 0x00020010    ; 008c0: global_load_b32 v24, v16, s[0:1] offset:512 scale_offset
    dd 0xbf880f9f    ; 008cc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 008d0: s_clause 0x1
    dd 0xee050000, 0x0001000c, 0x00040010    ; 008d4: global_load_b32 v12, v16, s[0:1] offset:1024 scale_offset
    dd 0xee050000, 0x00010017, 0x00060010    ; 008e0: global_load_b32 v23, v16, s[0:1] offset:1536 scale_offset
    dd 0xbfc00002    ; 008ec: s_wait_loadcnt 0x2
    dd 0xcad43115, 0x1c1c3115    ; 008f0: v_dual_min_num_f32 v28, v21, v24 :: v_dual_max_num_f32 v29, v21, v24
    dd 0x7c2c3115    ; 008f8: v_cmp_ge_f32_e32 vcc_lo, v21, v24
    dd 0xbfc50000    ; 008fc: s_wait_xcnt 0x0
    dd 0xd4160000, 0x02021504    ; 00900: v_cmp_ge_f32_e64 s0, v4, v10
    dd 0xbfc00001    ; 00908: s_wait_loadcnt 0x1
    dd 0xcad61906, 0x19181504    ; 0090c: v_dual_min_num_f32 v25, v6, v12 :: v_dual_min_num_f32 v24, v4, v10
    dd 0xca941906, 0x1b1a1504    ; 00914: v_dual_max_num_f32 v27, v6, v12 :: v_dual_max_num_f32 v26, v4, v10
    dd 0xd4160001, 0x02021906    ; 0091c: v_cmp_ge_f32_e64 s1, v6, v12
    dd 0xbfc00000    ; 00924: s_wait_loadcnt 0x0
    dd 0xcf2ca113, 0x00170113, 0x06001704    ; 00928: v_dual_min_num_f32 v4, v19, v23 :: v_dual_max_num_f32 v6, v19, v23
    dd 0xd4160002, 0x02022f13    ; 00934: v_cmp_ge_f32_e64 s2, v19, v23
    dd 0x08143b1c    ; 0093c: v_sub_f32_e32 v10, v28, v29
    dd 0xcc294218, 0x5a023518    ; 00940: v_pk_add_f32 v[24:25], v[24:25], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xbf870194    ; 00948: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca0a0102, 0x13020d04    ; 0094c: v_dual_mov_b32 v19, v2 :: v_dual_sub_f32 v2, v4, v6
    dd 0xca060108, 0x150414ff, 0x3fb8aa3b    ; 00954: v_dual_mov_b32 v21, v8 :: v_dual_mul_f32 v4, 0x3fb8aa3b, v10
    dd 0xd41b0003, 0x020214ff, 0xc2ce8ed0    ; 00960: v_cmp_ngt_f32_e64 s3, 0xc2ce8ed0, v10
    dd 0xd41e0004, 0x020214ff, 0x42b17218    ; 0096c: v_cmp_nlt_f32_e64 s4, 0x42b17218, v10
    dd 0x100c32ff, 0x3fb8aa3b    ; 00978: v_mul_f32_e32 v6, 0x3fb8aa3b, v25
    dd 0xd41b0005, 0x020232ff, 0xc2ce8ed0    ; 00980: v_cmp_ngt_f32_e64 s5, 0xc2ce8ed0, v25
    dd 0xd41e0006, 0x020232ff, 0x42b17218    ; 0098c: v_cmp_nlt_f32_e64 s6, 0x42b17218, v25
    dd 0x101030ff, 0x3fb8aa3b    ; 00998: v_mul_f32_e32 v8, 0x3fb8aa3b, v24
    dd 0xd41b0007, 0x020230ff, 0xc2ce8ed0    ; 009a0: v_cmp_ngt_f32_e64 s7, 0xc2ce8ed0, v24
    dd 0xd41e0008, 0x020230ff, 0x42b17218    ; 009ac: v_cmp_nlt_f32_e64 s8, 0x42b17218, v24
    dd 0x101804ff, 0x3fb8aa3b    ; 009b8: v_mul_f32_e32 v12, 0x3fb8aa3b, v2
    dd 0xd41b0009, 0x020204ff, 0xc2ce8ed0    ; 009c0: v_cmp_ngt_f32_e64 s9, 0xc2ce8ed0, v2
    dd 0xd41e000a, 0x020204ff, 0x42b17218    ; 009cc: v_cmp_nlt_f32_e64 s10, 0x42b17218, v2
    dd 0xd6130017, 0x8411ff0a, 0x3fb8aa3b    ; 009d8: v_fma_f32 v23, v10, 0x3fb8aa3b, -v4
    dd 0x7e344704    ; 009e4: v_rndne_f32_e32 v26, v4
    dd 0xd613001b, 0x8419ff19, 0x3fb8aa3b    ; 009e8: v_fma_f32 v27, v25, 0x3fb8aa3b, -v6
    dd 0x7e384706    ; 009f4: v_rndne_f32_e32 v28, v6
    dd 0xd613001d, 0x8421ff18, 0x3fb8aa3b    ; 009f8: v_fma_f32 v29, v24, 0x3fb8aa3b, -v8
    dd 0x7e3c4708    ; 00a04: v_rndne_f32_e32 v30, v8
    dd 0xd613001f, 0x8431ff02, 0x3fb8aa3b    ; 00a08: v_fma_f32 v31, v2, 0x3fb8aa3b, -v12
    dd 0x7e40470c    ; 00a14: v_rndne_f32_e32 v32, v12
    dd 0x562e14ff, 0x32a5705f    ; 00a18: v_fmac_f32_e32 v23, 0x32a5705f, v10
    dd 0x08083504    ; 00a20: v_sub_f32_e32 v4, v4, v26
    dd 0x7e14111a    ; 00a24: v_cvt_i32_f32_e32 v10, v26
    dd 0xc80a32ff, 0x1b063906, 0x32a5705f    ; 00a28: v_dual_fmac_f32 v27, 0x32a5705f, v25 :: v_dual_sub_f32 v6, v6, v28
    dd 0x7e32111c    ; 00a34: v_cvt_i32_f32_e32 v25, v28
    dd 0xc80a30ff, 0x1d083d08, 0x32a5705f    ; 00a38: v_dual_fmac_f32 v29, 0x32a5705f, v24 :: v_dual_sub_f32 v8, v8, v30
    dd 0x7e30111e    ; 00a44: v_cvt_i32_f32_e32 v24, v30
    dd 0xc80a04ff, 0x1f02410c, 0x32a5705f    ; 00a48: v_dual_fmac_f32 v31, 0x32a5705f, v2 :: v_dual_sub_f32 v2, v12, v32
    dd 0x7e181120    ; 00a54: v_cvt_i32_f32_e32 v12, v32
    dd 0x06082f04    ; 00a58: v_add_f32_e32 v4, v4, v23
    dd 0xcf104106, 0x001b0108, 0x08001d06    ; 00a5c: v_dual_add_f32 v6, v6, v27 :: v_dual_add_f32 v8, v8, v29
    dd 0xbf870194    ; 00a68: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06043f02    ; 00a6c: v_add_f32_e32 v2, v2, v31
    dd 0x7e084b04    ; 00a70: v_exp_f32_e32 v4, v4
    dd 0xbf870112    ; 00a74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e0c4b06    ; 00a78: v_exp_f32_e32 v6, v6
    dd 0x7e104b08    ; 00a7c: v_exp_f32_e32 v8, v8
    dd 0xbf8703a1    ; 00a80: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0x7e044b02    ; 00a84: v_exp_f32_e32 v2, v2
    dd 0xd71c0004, 0x02021504    ; 00a88: v_ldexp_f32 v4, v4, v10
    dd 0xd71c0006, 0x02023306    ; 00a90: v_ldexp_f32 v6, v6, v25
    dd 0xbf870196    ; 00a98: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd71c0008, 0x02023108    ; 00a9c: v_ldexp_f32 v8, v8, v24
    dd 0xd5010004, 0x000e0880    ; 00aa4: v_cndmask_b32_e64 v4, 0, v4, s3
    dd 0xbf870195    ; 00aac: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd71c0002, 0x02021902    ; 00ab0: v_ldexp_f32 v2, v2, v12
    dd 0xcf249080, 0x05060080, 0x08070806    ; 00ab8: v_dual_cndmask_b32 v6, 0, v6, s5 :: v_dual_cndmask_b32 v8, 0, v8, s7
    dd 0xbf870193    ; 00ac4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010004, 0x001208ff, 0x7f800000    ; 00ac8: v_cndmask_b32_e64 v4, 0x7f800000, v4, s4
    dd 0xd5010002, 0x00260480    ; 00ad4: v_cndmask_b32_e64 v2, 0, v2, s9
    dd 0xbf870213    ; 00adc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010019, 0x001a0cff, 0x7f800000    ; 00ae0: v_cndmask_b32_e64 v25, 0x7f800000, v6, s6
    dd 0xd5010018, 0x002210ff, 0x7f800000    ; 00aec: v_cndmask_b32_e64 v24, 0x7f800000, v8, s8
    dd 0xbf870214    ; 00af8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010006, 0x01a9e504    ; 00afc: v_cndmask_b32_e64 v6, v4, 1.0, vcc_lo
    dd 0xd5010002, 0x002a04ff, 0x7f800000    ; 00b04: v_cndmask_b32_e64 v2, 0x7f800000, v2, s10
    dd 0xcf2440f2, 0x6a0400f2, 0x0a000408    ; 00b10: v_dual_cndmask_b32 v8, 1.0, v4, vcc_lo :: v_dual_add_f32 v10, 1.0, v4
    dd 0xd501001b, 0x0005e519    ; 00b1c: v_cndmask_b32_e64 v27, v25, 1.0, s1
    dd 0xd501001a, 0x0001e518    ; 00b24: v_cndmask_b32_e64 v26, v24, 1.0, s0
    dd 0xcf2490f2, 0x011900f2, 0x1c00181d    ; 00b2c: v_dual_cndmask_b32 v29, 1.0, v25, s1 :: v_dual_cndmask_b32 v28, 1.0, v24, s0
    dd 0xcc294018, 0x0a01e518    ; 00b38: v_pk_add_f32 v[24:25], v[24:25], 1.0 op_sel_hi:[1,0]
    dd 0xd5010017, 0x0009e502    ; 00b40: v_cndmask_b32_e64 v23, v2, 1.0, s2
    dd 0xcf2440f2, 0x020200f2, 0x0200021e    ; 00b48: v_dual_cndmask_b32 v30, 1.0, v2, s2 :: v_dual_add_f32 v2, 1.0, v2
    dd 0x100c0d05    ; 00b54: v_mul_f32_e32 v6, v5, v6
    dd 0x1010110d    ; 00b58: v_mul_f32_e32 v8, v13, v8
    dd 0xcc284004, 0x1a023512    ; 00b5c: v_pk_mul_f32 v[4:5], v[18:19], v[26:27]
    dd 0xcc28400c, 0x1a023914    ; 00b64: v_pk_mul_f32 v[12:13], v[20:21], v[28:29]
    dd 0xc8c62f07, 0x07123d16    ; 00b6c: v_dual_mul_f32 v7, v7, v23 :: v_dual_mul_f32 v18, v22, v30
    dd 0xbf870194    ; 00b74: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x060c1106    ; 00b78: v_add_f32_e32 v6, v6, v8
    dd 0xcc294004, 0x1a021904    ; 00b7c: v_pk_add_f32 v[4:5], v[4:5], v[12:13]
    dd 0xbf870193    ; 00b84: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x060e2507    ; 00b88: v_add_f32_e32 v7, v7, v18
    dd 0xd6fc7c08, 0x041a150a    ; 00b8c: v_div_scale_f32 v8, null, v10, v10, v6
    dd 0xd6fc6a0c, 0x041a1506    ; 00b94: v_div_scale_f32 v12, vcc_lo, v6, v10, v6
    dd 0xbf870194    ; 00b9c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6fc7c0d, 0x04123118    ; 00ba0: v_div_scale_f32 v13, null, v24, v24, v4
    dd 0x7e245508    ; 00ba8: v_rcp_f32_e32 v18, v8
    dd 0xd6fc0013, 0x04123104    ; 00bac: v_div_scale_f32 v19, s0, v4, v24, v4
    dd 0xd6fc7c14, 0x04163319    ; 00bb4: v_div_scale_f32 v20, null, v25, v25, v5
    dd 0xd6fc0115, 0x04163305    ; 00bbc: v_div_scale_f32 v21, s1, v5, v25, v5
    dd 0x7e2c550d    ; 00bc4: v_rcp_f32_e32 v22, v13
    dd 0xd6fc7c17, 0x041e0502    ; 00bc8: v_div_scale_f32 v23, null, v2, v2, v7
    dd 0xd6fc021a, 0x041e0507    ; 00bd0: v_div_scale_f32 v26, s2, v7, v2, v7
    dd 0x7e365514    ; 00bd8: v_rcp_f32_e32 v27, v20
    dd 0xd613001c, 0x23ca2508    ; 00bdc: v_fma_f32 v28, -v8, v18, 1.0
    dd 0xbf870393    ; 00be4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(TRANS32_DEP_3)
    dd 0x7e3a5517    ; 00be8: v_rcp_f32_e32 v29, v23
    dd 0xd613001e, 0x23ca2d0d    ; 00bec: v_fma_f32 v30, -v13, v22, 1.0
    dd 0xbf870312    ; 00bf4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0x5624251c    ; 00bf8: v_fmac_f32_e32 v18, v28, v18
    dd 0xd613001c, 0x23ca3714    ; 00bfc: v_fma_f32 v28, -v20, v27, 1.0
    dd 0xbf870293    ; 00c04: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x562c2d1e    ; 00c08: v_fmac_f32_e32 v22, v30, v22
    dd 0xd613001e, 0x23ca3b17    ; 00c0c: v_fma_f32 v30, -v23, v29, 1.0
    dd 0xbf870194    ; 00c14: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x103e250c    ; 00c18: v_mul_f32_e32 v31, v12, v18
    dd 0xc806371c, 0x1b1c2d13    ; 00c1c: v_dual_fmac_f32 v27, v28, v27 :: v_dual_mul_f32 v28, v19, v22
    dd 0xbf870112    ; 00c24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf01311e, 0x001d1108, 0x1e0c1f1d    ; 00c28: v_dual_fmac_f32 v29, v30, v29 :: v_dual_fma_f32 v30, -v8, v31, v12
    dd 0x10403715    ; 00c34: v_mul_f32_e32 v32, v21, v27
    dd 0xbf870112    ; 00c38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf4c310d, 0x131c031a, 0x22001d21    ; 00c3c: v_dual_fma_f32 v33, -v13, v28, v19 :: v_dual_mul_f32 v34, v26, v29
    dd 0xcf01311e, 0x00121114, 0x1e15201f    ; 00c48: v_dual_fmac_f32 v31, v30, v18 :: v_dual_fma_f32 v30, -v20, v32, v21
    dd 0xbf870112    ; 00c54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x56382d21    ; 00c58: v_fmac_f32_e32 v28, v33, v22
    dd 0xcf4d3117, 0x1a221308, 0x080c1f21    ; 00c5c: v_dual_fma_f32 v33, -v23, v34, v26 :: v_dual_fma_f32 v8, -v8, v31, v12
    dd 0xbf870112    ; 00c68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf01311e, 0x001b110d, 0x0c131c20    ; 00c6c: v_dual_fmac_f32 v32, v30, v27 :: v_dual_fma_f32 v12, -v13, v28, v19
    dd 0x56443b21    ; 00c78: v_fmac_f32_e32 v34, v33, v29
    dd 0xbf8701a3    ; 00c7c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6370008, 0x047e2508    ; 00c80: v_div_fmas_f32 v8, v8, v18, v31
    dd 0xbeea0000    ; 00c88: s_mov_b32 vcc_lo, s0
    dd 0xd613000d, 0x24564114    ; 00c8c: v_fma_f32 v13, -v20, v32, v21
    dd 0xd637000c, 0x04722d0c    ; 00c94: v_div_fmas_f32 v12, v12, v22, v28
    dd 0xbeea0001    ; 00c9c: s_mov_b32 vcc_lo, s1
    dd 0xd6130012, 0x246a4517    ; 00ca0: v_fma_f32 v18, -v23, v34, v26
    dd 0xd6270006, 0x041a1508    ; 00ca8: v_div_fixup_f32 v6, v8, v10, v6
    dd 0xd6370008, 0x0482370d    ; 00cb0: v_div_fmas_f32 v8, v13, v27, v32
    dd 0xd6270004, 0x0412310c    ; 00cb8: v_div_fixup_f32 v4, v12, v24, v4
    dd 0xbeea0002    ; 00cc0: s_mov_b32 vcc_lo, s2
    dd 0xd637000a, 0x048a3b12    ; 00cc4: v_div_fmas_f32 v10, v18, v29, v34
    dd 0xd610000c, 0x02052106    ; 00ccc: v_bfe_u32 v12, v6, 16, 1
    dd 0xd6270005, 0x04163308    ; 00cd4: v_div_fixup_f32 v5, v8, v25, v5
    dd 0x32100890    ; 00cdc: v_lshrrev_b32_e32 v8, 16, v4
    dd 0xbf870214    ; 00ce0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6270002, 0x041e050a    ; 00ce4: v_div_fixup_f32 v2, v10, v2, v7
    dd 0xd6550006, 0x03fe1906, 0x00007fff    ; 00cec: v_add3_u32 v6, v6, v12, 0x7fff
    dd 0xbf870193    ; 00cf8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf552090, 0x00050081, 0x08400807    ; 00cfc: v_dual_lshrrev_b32 v7, 16, v5 :: v_dual_bitop2_b32 v8, 1, v8 bitop3:0x40
    dd 0xd610000a, 0x02052102    ; 00d08: v_bfe_u32 v10, v2, 16, 1
    dd 0xbf870193    ; 00d10: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36180cff, 0xffff0000    ; 00d14: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x360e0e81    ; 00d1c: v_and_b32_e32 v7, 1, v7
    dd 0xcc3d180d, 0x9a020d06    ; 00d20: v_fma_mix_f32_bf16 v13, v6, v6, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd6550004, 0x03fe1104, 0x00007fff    ; 00d28: v_add3_u32 v4, v4, v8, 0x7fff
    dd 0xd6550002, 0x03fe1502, 0x00007fff    ; 00d34: v_add3_u32 v2, v2, v10, 0x7fff
    dd 0xbf870194    ; 00d40: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6550005, 0x03fe0f05, 0x00007fff    ; 00d44: v_add3_u32 v5, v5, v7, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 00d50: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0xbf870193    ; 00d58: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x361004ff, 0xffff0000    ; 00d5c: v_and_b32_e32 v8, 0xffff0000, v2
    dd 0x360a0aff, 0xffff0000    ; 00d64: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0xbf870091    ; 00d6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc284006, 0x1a020904    ; 00d70: v_pk_mul_f32 v[6:7], v[4:5], v[4:5]
    dd 0x06041b06    ; 00d78: v_add_f32_e32 v2, v6, v13
    dd 0xbf870001    ; 00d7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06040f02    ; 00d80: v_add_f32_e32 v2, v2, v7
    dd 0xf4000087, 0xf800000c    ; 00d84: s_load_b32 s2, s[14:15], 0xc
    dd 0x100c1108    ; 00d8c: v_mul_f32_e32 v6, v8, v8
    dd 0xd44a0000, 0x02022080    ; 00d90: v_cmp_eq_u32_e64 s0, 0, v16
    dd 0x8504851d    ; 00d98: s_lshr_b32 s4, s29, 5
    dd 0xbe8500ff, 0x76543210    ; 00d9c: s_mov_b32 s5, 0x76543210
    dd 0xbe830080    ; 00da4: s_mov_b32 s3, 0
    dd 0x06040d02    ; 00da8: v_add_f32_e32 v2, v2, v6
    dd 0xbf870091    ; 00dac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e0c0302    ; 00db0: v_mov_b32_e32 v6, v2
    dd 0xd65c0006, 0x03fc0b06, 0xfedcba98    ; 00db4: v_permlanex16_b32 v6, v6, s5, 0xfedcba98
    dd 0xbf870091    ; 00dc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040d02    ; 00dc4: v_add_f32_e32 v2, v2, v6
    dd 0x060404fa, 0xff096802    ; 00dc8: v_add_f32_dpp v2, v2, v2 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 00dd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060404fa, 0xff096402    ; 00dd4: v_add_f32_dpp v2, v2, v2 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x060404fa, 0xff084e02    ; 00ddc: v_add_f32_dpp v2, v2, v2 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870001    ; 00de4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0c02fa, 0xff08b102    ; 00de8: v_mov_b32_dpp v6, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe812000    ; 00df0: s_and_saveexec_b32 s1, s0
    dd 0xbfa50007    ; 00df4: s_cbranch_execz 7
    dd 0xbf8704a1    ; 00df8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x06040d02    ; 00dfc: v_add_f32_e32 v2, v2, v6
    dd 0x84068204    ; 00e00: s_lshl_b32 s6, s4, 2
    dd 0x7e0c0206    ; 00e04: v_mov_b32_e32 v6, s6
    dd 0xbf880f9f    ; 00e08: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000206    ; 00e0c: ds_store_b32 v6, v2
    dd 0x8c7e017e    ; 00e14: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 00e18: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00e1c: s_barrier_signal -1
    dd 0xca220080, 0x07160690    ; 00e20: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v22, 16, v3
    dd 0xbf88ff83    ; 00e28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x300c2081    ; 00e2c: v_lshlrev_b32_e32 v6, 1, v16
    dd 0x36040083    ; 00e30: v_and_b32_e32 v2, 3, v0
    dd 0xbe8a00ff, 0xc3e00000    ; 00e34: s_mov_b32 s10, 0xc3e00000
    dd 0xbe8d0003    ; 00e3c: s_mov_b32 s13, s3
    dd 0x361a0eff, 0xffff0000    ; 00e40: v_and_b32_e32 v13, 0xffff0000, v7
    dd 0xbf870002    ; 00e48: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd44a0001, 0x02020480    ; 00e4c: v_cmp_eq_u32_e64 s1, 0, v2
    dd 0xbf94ffff    ; 00e54: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 00e58: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x12000007    ; 00e5c: ds_load_b128 v[18:21], v7
    dd 0xbfc60000    ; 00e64: s_wait_dscnt 0x0
    dd 0x7e0c0512    ; 00e68: v_readfirstlane_b32 s6, v18
    dd 0x7e0e0513    ; 00e6c: v_readfirstlane_b32 s7, v19
    dd 0x7e100514    ; 00e70: v_readfirstlane_b32 s8, v20
    dd 0x7e120515    ; 00e74: v_readfirstlane_b32 s9, v21
    dd 0xa0060706    ; 00e78: s_add_f32 s6, s6, s7
    dd 0xa0070908    ; 00e7c: s_add_f32 s7, s8, s9
    dd 0xbf87059b    ; 00e80: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0060706    ; 00e84: s_add_f32 s6, s6, s7
    dd 0xa206ff06, 0x3b000000    ; 00e88: s_mul_f32 s6, s6, 0x3b000000
    dd 0xbf87059b    ; 00e90: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa006ff06, 0x1e3ce508    ; 00e94: s_add_f32 s6, s6, 0x1e3ce508
    dd 0xa207ff06, 0x4f800000    ; 00e9c: s_mul_f32 s7, s6, 0x4f800000
    dd 0xbf41ff06, 0x0f800000    ; 00ea4: s_cmp_lt_f32 s6, 0xf800000
    dd 0xbf87049a    ; 00eac: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x98070607    ; 00eb0: s_cselect_b32 s7, s7, s6
    dd 0xd6880008, 0x02010007    ; 00eb4: v_s_sqrt_f32 s8, s7
    dd 0xd47e0009, 0x0201fe07, 0x00000260    ; 00ebc: v_cmp_class_f32_e64 s9, s7, 0x260
    dd 0xbe8b0007    ; 00ec8: s_mov_b32 s11, s7
    dd 0xbe8e0007    ; 00ecc: s_mov_b32 s14, s7
    dd 0xbf870495    ; 00ed0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x810fc108    ; 00ed4: s_add_co_i32 s15, s8, -1
    dd 0x8d11ff0f, 0x80000000    ; 00ed8: s_xor_b32 s17, s15, 0x80000000
    dd 0xbf870599    ; 00ee0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa38b0811    ; 00ee4: s_fmac_f32 s11, s17, s8
    dd 0xbf43800b    ; 00ee8: s_cmp_le_f32 s11, 0
    dd 0x980b080f    ; 00eec: s_cselect_b32 s11, s15, s8
    dd 0x810f8108    ; 00ef0: s_add_co_i32 s15, s8, 1
    dd 0xbf870499    ; 00ef4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d11ff0f, 0x80000000    ; 00ef8: s_xor_b32 s17, s15, 0x80000000
    dd 0xa38e0811    ; 00f00: s_fmac_f32 s14, s17, s8
    dd 0xbf8705cb    ; 00f04: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xbf44800e    ; 00f08: s_cmp_gt_f32 s14, 0
    dd 0x98080b0f    ; 00f0c: s_cselect_b32 s8, s15, s11
    dd 0xbf41ff06, 0x0f800000    ; 00f10: s_cmp_lt_f32 s6, 0xf800000
    dd 0xa206ff08, 0x37800000    ; 00f18: s_mul_f32 s6, s8, 0x37800000
    dd 0x98060806    ; 00f20: s_cselect_b32 s6, s6, s8
    dd 0xbf078009    ; 00f24: s_cmp_lg_u32 s9, 0
    dd 0x980b0607    ; 00f28: s_cselect_b32 s11, s7, s6
    dd 0x84868a26    ; 00f2c: s_lshl_b64 s[6:7], s[38:39], 10
    dd 0xd6fc7c02, 0x03c8160b    ; 00f30: v_div_scale_f32 v2, null, s11, s11, 1.0
    dd 0xd6fc6a0a, 0x03c816f2    ; 00f38: v_div_scale_f32 v10, vcc_lo, 1.0, s11, 1.0
    dd 0xbfc70000    ; 00f40: s_wait_kmcnt 0x0
    dd 0x84888902    ; 00f44: s_lshl_b64 s[8:9], s[2:3], 9
    dd 0xbf870002    ; 00f48: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e245502    ; 00f4c: v_rcp_f32_e32 v18, v2
    dd 0x3a2604ff, 0x80000000    ; 00f50: v_xor_b32_e32 v19, 0x80000000, v2
    dd 0xa9860618    ; 00f58: s_add_nc_u64 s[6:7], s[24:25], s[6:7]
    dd 0xa988081a    ; 00f5c: s_add_nc_u64 s[8:9], s[26:27], s[8:9]
    dd 0xa9860c06    ; 00f60: s_add_nc_u64 s[6:7], s[6:7], s[12:13]
    dd 0xa9882408    ; 00f64: s_add_nc_u64 s[8:9], s[8:9], s[36:37]
    dd 0xbf870299    ; 00f68: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x50042008    ; 00f6c: v_add_nc_u64_e32 v[2:3], s[8:9], v[16:17]
    dd 0xd6130011, 0x03ca2513    ; 00f70: v_fma_f32 v17, v19, v18, 1.0
    dd 0xbf870091    ; 00f78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56242511    ; 00f7c: v_fmac_f32_e32 v18, v17, v18
    dd 0x1022250a    ; 00f80: v_mul_f32_e32 v17, v10, v18
    dd 0xbf870091    ; 00f84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130014, 0x042a2313    ; 00f88: v_fma_f32 v20, v19, v17, v10
    dd 0x56222514    ; 00f90: v_fmac_f32_e32 v17, v20, v18
    dd 0xbf870091    ; 00f94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56142313    ; 00f98: v_fmac_f32_e32 v10, v19, v17
    dd 0xd637000a, 0x0446250a    ; 00f9c: v_div_fmas_f32 v10, v10, v18, v17
    dd 0xbf870091    ; 00fa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd627000a, 0x03c8170a    ; 00fa8: v_div_fixup_f32 v10, v10, s11, 1.0
    dd 0x1008090a    ; 00fb0: v_mul_f32_e32 v4, v10, v4
    dd 0xbf870091    ; 00fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10082d04    ; 00fb8: v_mul_f32_e32 v4, v4, v22
    dd 0xd6100011, 0x02052104    ; 00fbc: v_bfe_u32 v17, v4, 16, 1
    dd 0xbf8700c1    ; 00fc4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6550011, 0x03fe2304, 0x00007fff    ; 00fc8: v_add3_u32 v17, v4, v17, 0x7fff
    dd 0xbf880f9f    ; 00fd4: s_wait_alu depctr_va_vdst(0)
    dd 0xee094006, 0x08810000, 0x00000010    ; 00fd8: global_store_d16_hi_b16 v16, v17, s[6:7] scale_offset
    dd 0x360822ff, 0xffff0000    ; 00fe4: v_and_b32_e32 v4, 0xffff0000, v17
    dd 0x362408ff, 0x7fffffff    ; 00fec: v_and_b32_e32 v18, 0x7fffffff, v4
    dd 0xbf870091    ; 00ff4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0808fa, 0xff88b112    ; 00ff8: v_max_num_f32_dpp v4, v18, |v4| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0808fa, 0xff084e04    ; 01000: v_max_num_f32_dpp v4, v4, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01008: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0808fa, 0xff096404    ; 0100c: v_max_num_f32_dpp v4, v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0808fa, 0xff096804    ; 01014: v_max_num_f32_dpp v4, v4, v4 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 0101c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e240304    ; 01020: v_mov_b32_e32 v18, v4
    dd 0xd65c0012, 0x03fc0b12, 0xfedcba98    ; 01024: v_permlanex16_b32 v18, v18, s5, 0xfedcba98
    dd 0xbf870091    ; 01030: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0004, 0x03fe2504, 0x38d1b717    ; 01034: v_max3_num_f32 v4, v4, v18, 0x38d1b717
    dd 0xd6fc7c12, 0x0411feff, 0x43e00000    ; 01040: v_div_scale_f32 v18, null, 0x43e00000, 0x43e00000, v4
    dd 0xd6fc6a13, 0x0411ff04, 0x43e00000    ; 0104c: v_div_scale_f32 v19, vcc_lo, v4, 0x43e00000, v4
    dd 0xbf8702a2    ; 01058: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e285512    ; 0105c: v_rcp_f32_e32 v20, v18
    dd 0x7e000000    ; 01060: v_nop
    dd 0xd6130015, 0x23ca2912    ; 01064: v_fma_f32 v21, -v18, v20, 1.0
    dd 0xbf870091    ; 0106c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56282915    ; 01070: v_fmac_f32_e32 v20, v21, v20
    dd 0x102a2913    ; 01074: v_mul_f32_e32 v21, v19, v20
    dd 0xbf870091    ; 01078: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130016, 0x244e2b12    ; 0107c: v_fma_f32 v22, -v18, v21, v19
    dd 0x562a2916    ; 01084: v_fmac_f32_e32 v21, v22, v20
    dd 0xbf870091    ; 01088: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130012, 0x244e2b12    ; 0108c: v_fma_f32 v18, -v18, v21, v19
    dd 0xd6370012, 0x04562912    ; 01094: v_div_fmas_f32 v18, v18, v20, v21
    dd 0xbf870091    ; 0109c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270004, 0x0411ff12, 0x43e00000    ; 010a0: v_div_fixup_f32 v4, v18, 0x43e00000, v4
    dd 0x4a0808ff, 0x007fffff    ; 010ac: v_add_nc_u32_e32 v4, 0x7fffff, v4
    dd 0xbf870091    ; 010b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32080897    ; 010b8: v_lshrrev_b32_e32 v4, 23, v4
    dd 0x262408ff, 0x000000fe    ; 010bc: v_min_u32_e32 v18, 0xfe, v4
    dd 0x7c9a0880    ; 010c4: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbf870092    ; 010c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02082481    ; 010cc: v_cndmask_b32_e32 v4, 1, v18, vcc_lo
    dd 0x30240897    ; 010d0: v_lshlrev_b32_e32 v18, 23, v4
    dd 0x7c9a08ff, 0x000000fe    ; 010d4: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v4
    dd 0xbf870092    ; 010dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2424ff, 0x7f000000    ; 010e0: v_sub_nc_u32_e32 v18, 0x7f000000, v18
    dd 0x022424ff, 0x00400000    ; 010e8: v_cndmask_b32_e32 v18, 0x400000, v18, vcc_lo
    dd 0xbf870091    ; 010f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc3d0812, 0x8a022511    ; 010f4: v_fma_mix_f32_bf16 v18, v17, v18, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xd6690012, 0x03fc1512, 0x43e00000    ; 010fc: v_maxmin_num_f32 v18, v18, s10, 0x43e00000
    dd 0xbf870091    ; 01108: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e2602fa, 0xff08b112    ; 0110c: v_mov_b32_dpp v19, v18 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xd769000d, 0x02022712    ; 01114: v_cvt_pk_fp8_f32 v13.l, v18, v19
    dd 0xbf870001    ; 0111c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e2402fa, 0xff084e0d    ; 01120: v_mov_b32_dpp v18, v13 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbfc50000    ; 01128: s_wait_xcnt 0x0
    dd 0xbe852001    ; 0112c: s_and_saveexec_b32 s5, s1
    dd 0xbfa5000a    ; 01130: s_cbranch_execz 10
    dd 0xbf88ff83    ; 01134: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30202490    ; 01138: v_lshlrev_b32_e32 v16, 16, v18
    dd 0xbf870001    ; 0113c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd657000d, 0x0441ff0d, 0x0000ffff    ; 01140: v_and_or_b32 v13, v13, 0xffff, v16
    dd 0xbf880f9f    ; 0114c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x06800000, 0x00000002    ; 01150: global_store_b32 v[2:3], v13, off
    dd 0xbfc50000    ; 0115c: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 01160: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf88ff83    ; 01164: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c06    ; 01168: v_add_nc_u64_e32 v[6:7], s[6:7], v[6:7]
    dd 0x84828402    ; 0116c: s_lshl_b64 s[2:3], s[2:3], 4
    dd 0xbe850080    ; 01170: s_mov_b32 s5, 0
    dd 0xa9820222    ; 01174: s_add_nc_u64 s[2:3], s[34:35], s[2:3]
    dd 0xbf870009    ; 01178: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9820402    ; 0117c: s_add_nc_u64 s[2:3], s[2:3], s[4:5]
    dd 0xbe842000    ; 01180: s_and_saveexec_b32 s4, s0
    dd 0xbfa50005    ; 01184: s_cbranch_execz 5
    dd 0x7e1a0280    ; 01188: v_mov_b32_e32 v13, 0
    dd 0xbf880f9f    ; 0118c: s_wait_alu depctr_va_vdst(0)
    dd 0xee060002, 0x02000000, 0x0000000d    ; 01190: global_store_b8 v13, v4, s[2:3]
    dd 0xbfc50000    ; 0119c: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 011a0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xc8e2190a, 0x0c0a1690    ; 011a4: v_dual_mul_f32 v12, v10, v12 :: v_dual_lshlrev_b32 v11, 16, v11
    dd 0xbf88ff83    ; 011ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e080280    ; 011b0: v_mov_b32_e32 v4, 0
    dd 0x7e083880    ; 011b4: v_mov_b16_e32 v4.l, 0
    dd 0xbe8400ff, 0x76543210    ; 011b8: s_mov_b32 s4, 0x76543210
    dd 0xbe8500ff, 0xc3e00000    ; 011c0: s_mov_b32 s5, 0xc3e00000
    dd 0x1016170c    ; 011c8: v_mul_f32_e32 v11, v12, v11
    dd 0xbf870091    ; 011cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000c, 0x0205210b    ; 011d0: v_bfe_u32 v12, v11, 16, 1
    dd 0xd655000d, 0x03fe190b, 0x00007fff    ; 011d8: v_add3_u32 v13, v11, v12, 0x7fff
    dd 0xbf880f9f    ; 011e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee09407c, 0x06800000, 0x00010006    ; 011e8: global_store_d16_hi_b16 v[6:7], v13, off offset:256
    dd 0x36161aff, 0xffff0000    ; 011f4: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xbf870091    ; 011fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361816ff, 0x7fffffff    ; 01200: v_and_b32_e32 v12, 0x7fffffff, v11
    dd 0x2c1616fa, 0xff88b10c    ; 01208: v_max_num_f32_dpp v11, v12, |v11| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01210: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c1616fa, 0xff084e0b    ; 01214: v_max_num_f32_dpp v11, v11, v11 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c1616fa, 0xff09640b    ; 0121c: v_max_num_f32_dpp v11, v11, v11 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01224: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c1616fa, 0xff09680b    ; 01228: v_max_num_f32_dpp v11, v11, v11 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e18030b    ; 01230: v_mov_b32_e32 v12, v11
    dd 0xbf870091    ; 01234: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd65c000c, 0x03fc090c, 0xfedcba98    ; 01238: v_permlanex16_b32 v12, v12, s4, 0xfedcba98
    dd 0xd62a000b, 0x03fe190b, 0x38d1b717    ; 01244: v_max3_num_f32 v11, v11, v12, 0x38d1b717
    dd 0xbf870121    ; 01250: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c0c, 0x042dfeff, 0x43e00000    ; 01254: v_div_scale_f32 v12, null, 0x43e00000, 0x43e00000, v11
    dd 0xd6fc6a10, 0x042dff0b, 0x43e00000    ; 01260: v_div_scale_f32 v16, vcc_lo, v11, 0x43e00000, v11
    dd 0x7e22550c    ; 0126c: v_rcp_f32_e32 v17, v12
    dd 0x7e000000    ; 01270: v_nop
    dd 0xbf870095    ; 01274: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130012, 0x23ca230c    ; 01278: v_fma_f32 v18, -v12, v17, 1.0
    dd 0x56222312    ; 01280: v_fmac_f32_e32 v17, v18, v17
    dd 0xbf870091    ; 01284: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10242310    ; 01288: v_mul_f32_e32 v18, v16, v17
    dd 0xd6130013, 0x2442250c    ; 0128c: v_fma_f32 v19, -v12, v18, v16
    dd 0xbf870091    ; 01294: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56242313    ; 01298: v_fmac_f32_e32 v18, v19, v17
    dd 0xd613000c, 0x2442250c    ; 0129c: v_fma_f32 v12, -v12, v18, v16
    dd 0xbf870091    ; 012a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd637000c, 0x044a230c    ; 012a8: v_div_fmas_f32 v12, v12, v17, v18
    dd 0xd627000b, 0x042dff0c, 0x43e00000    ; 012b0: v_div_fixup_f32 v11, v12, 0x43e00000, v11
    dd 0xbf870091    ; 012bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1616ff, 0x007fffff    ; 012c0: v_add_nc_u32_e32 v11, 0x7fffff, v11
    dd 0x32161697    ; 012c8: v_lshrrev_b32_e32 v11, 23, v11
    dd 0xbf870121    ; 012cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x261816ff, 0x000000fe    ; 012d0: v_min_u32_e32 v12, 0xfe, v11
    dd 0x7c9a1680    ; 012d8: v_cmp_ne_u32_e32 vcc_lo, 0, v11
    dd 0x02161881    ; 012dc: v_cndmask_b32_e32 v11, 1, v12, vcc_lo
    dd 0xbf870121    ; 012e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30181697    ; 012e4: v_lshlrev_b32_e32 v12, 23, v11
    dd 0x7c9a16ff, 0x000000fe    ; 012e8: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v11
    dd 0x4c1818ff, 0x7f000000    ; 012f0: v_sub_nc_u32_e32 v12, 0x7f000000, v12
    dd 0xbf870091    ; 012f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x021818ff, 0x00400000    ; 012fc: v_cndmask_b32_e32 v12, 0x400000, v12, vcc_lo
    dd 0xcc3d080c, 0x8a02190d    ; 01304: v_fma_mix_f32_bf16 v12, v13, v12, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf870091    ; 0130c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd669000c, 0x03fc0b0c, 0x43e00000    ; 01310: v_maxmin_num_f32 v12, v12, s5, 0x43e00000
    dd 0x7e2002fa, 0xff08b10c    ; 0131c: v_mov_b32_dpp v16, v12 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01324: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690004, 0x0202210c    ; 01328: v_cvt_pk_fp8_f32 v4.l, v12, v16
    dd 0x7e1802fa, 0xff084e04    ; 01330: v_mov_b32_dpp v12, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbfc50000    ; 01338: s_wait_xcnt 0x0
    dd 0xbe842001    ; 0133c: s_and_saveexec_b32 s4, s1
    dd 0xbfa50009    ; 01340: s_cbranch_execz 9
    dd 0xbf870091    ; 01344: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30181890    ; 01348: v_lshlrev_b32_e32 v12, 16, v12
    dd 0xd6570004, 0x0431ff04, 0x0000ffff    ; 0134c: v_and_or_b32 v4, v4, 0xffff, v12
    dd 0xbf880f9f    ; 01358: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02000000, 0x00008002    ; 0135c: global_store_b32 v[2:3], v4, off offset:128
    dd 0xbfc50000    ; 01368: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 0136c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe842000    ; 01370: s_and_saveexec_b32 s4, s0
    dd 0xbfa50006    ; 01374: s_cbranch_execz 6
    dd 0xbf88ff83    ; 01378: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e080280    ; 0137c: v_mov_b32_e32 v4, 0
    dd 0xbf880f9f    ; 01380: s_wait_alu depctr_va_vdst(0)
    dd 0xee060002, 0x05800000, 0x00000404    ; 01384: global_store_b8 v4, v11, s[2:3] offset:4
    dd 0xbfc50000    ; 01390: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 01394: s_or_b32 exec_lo, exec_lo, s4
    dd 0x30121290    ; 01398: v_lshlrev_b32_e32 v9, 16, v9
    dd 0xbf88ff83    ; 0139c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8d00b0a, 0x05040080    ; 013a0: v_dual_mul_f32 v5, v10, v5 :: v_dual_mov_b32 v4, 0
    dd 0x7e083880    ; 013a8: v_mov_b16_e32 v4.l, 0
    dd 0xbe8400ff, 0x76543210    ; 013ac: s_mov_b32 s4, 0x76543210
    dd 0xbf870092    ; 013b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a1305    ; 013b8: v_mul_f32_e32 v5, v5, v9
    dd 0xd6100009, 0x02052105    ; 013bc: v_bfe_u32 v9, v5, 16, 1
    dd 0xbf8700c1    ; 013c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd655000b, 0x03fe1305, 0x00007fff    ; 013c8: v_add3_u32 v11, v5, v9, 0x7fff
    dd 0xbf880f9f    ; 013d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee09407c, 0x05800000, 0x00020006    ; 013d8: global_store_d16_hi_b16 v[6:7], v11, off offset:512
    dd 0x360a16ff, 0xffff0000    ; 013e4: v_and_b32_e32 v5, 0xffff0000, v11
    dd 0x36120aff, 0x7fffffff    ; 013ec: v_and_b32_e32 v9, 0x7fffffff, v5
    dd 0xbf870091    ; 013f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0a0afa, 0xff88b109    ; 013f8: v_max_num_f32_dpp v5, v9, |v5| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0a0afa, 0xff084e05    ; 01400: v_max_num_f32_dpp v5, v5, v5 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01408: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0a0afa, 0xff096405    ; 0140c: v_max_num_f32_dpp v5, v5, v5 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0a0afa, 0xff096805    ; 01414: v_max_num_f32_dpp v5, v5, v5 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 0141c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e120305    ; 01420: v_mov_b32_e32 v9, v5
    dd 0xd65c0009, 0x03fc0909, 0xfedcba98    ; 01424: v_permlanex16_b32 v9, v9, s4, 0xfedcba98
    dd 0xbf870091    ; 01430: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0005, 0x03fe1305, 0x38d1b717    ; 01434: v_max3_num_f32 v5, v5, v9, 0x38d1b717
    dd 0xd6fc7c09, 0x0415feff, 0x43e00000    ; 01440: v_div_scale_f32 v9, null, 0x43e00000, 0x43e00000, v5
    dd 0xd6fc6a0c, 0x0415ff05, 0x43e00000    ; 0144c: v_div_scale_f32 v12, vcc_lo, v5, 0x43e00000, v5
    dd 0xbf8702a2    ; 01458: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e1a5509    ; 0145c: v_rcp_f32_e32 v13, v9
    dd 0x7e000000    ; 01460: v_nop
    dd 0xd6130010, 0x23ca1b09    ; 01464: v_fma_f32 v16, -v9, v13, 1.0
    dd 0xbf870091    ; 0146c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561a1b10    ; 01470: v_fmac_f32_e32 v13, v16, v13
    dd 0x10201b0c    ; 01474: v_mul_f32_e32 v16, v12, v13
    dd 0xbf870091    ; 01478: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x24322109    ; 0147c: v_fma_f32 v17, -v9, v16, v12
    dd 0x56201b11    ; 01484: v_fmac_f32_e32 v16, v17, v13
    dd 0xbf870091    ; 01488: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130009, 0x24322109    ; 0148c: v_fma_f32 v9, -v9, v16, v12
    dd 0xd6370009, 0x04421b09    ; 01494: v_div_fmas_f32 v9, v9, v13, v16
    dd 0xbf870091    ; 0149c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270005, 0x0415ff09, 0x43e00000    ; 014a0: v_div_fixup_f32 v5, v9, 0x43e00000, v5
    dd 0x4a0a0aff, 0x007fffff    ; 014ac: v_add_nc_u32_e32 v5, 0x7fffff, v5
    dd 0xbf870091    ; 014b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x320a0a97    ; 014b8: v_lshrrev_b32_e32 v5, 23, v5
    dd 0x26120aff, 0x000000fe    ; 014bc: v_min_u32_e32 v9, 0xfe, v5
    dd 0x7c9a0a80    ; 014c4: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbf870092    ; 014c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a1281    ; 014cc: v_cndmask_b32_e32 v5, 1, v9, vcc_lo
    dd 0x30120a97    ; 014d0: v_lshlrev_b32_e32 v9, 23, v5
    dd 0x7c9a0aff, 0x000000fe    ; 014d4: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v5
    dd 0xbf870092    ; 014dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c1212ff, 0x7f000000    ; 014e0: v_sub_nc_u32_e32 v9, 0x7f000000, v9
    dd 0x021212ff, 0x00400000    ; 014e8: v_cndmask_b32_e32 v9, 0x400000, v9, vcc_lo
    dd 0xbf870091    ; 014f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc3d0809, 0x8a02130b    ; 014f4: v_fma_mix_f32_bf16 v9, v11, v9, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xd6690009, 0x03fc0b09, 0x43e00000    ; 014fc: v_maxmin_num_f32 v9, v9, s5, 0x43e00000
    dd 0xbf870091    ; 01508: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e1802fa, 0xff08b109    ; 0150c: v_mov_b32_dpp v12, v9 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xd7690004, 0x02021909    ; 01514: v_cvt_pk_fp8_f32 v4.l, v9, v12
    dd 0xbf870001    ; 0151c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e1202fa, 0xff084e04    ; 01520: v_mov_b32_dpp v9, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbfc50000    ; 01528: s_wait_xcnt 0x0
    dd 0xbe842001    ; 0152c: s_and_saveexec_b32 s4, s1
    dd 0xbfa50009    ; 01530: s_cbranch_execz 9
    dd 0xbf870091    ; 01534: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30121290    ; 01538: v_lshlrev_b32_e32 v9, 16, v9
    dd 0xd6570004, 0x0425ff04, 0x0000ffff    ; 0153c: v_and_or_b32 v4, v4, 0xffff, v9
    dd 0xbf880f9f    ; 01548: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02000000, 0x00010002    ; 0154c: global_store_b32 v[2:3], v4, off offset:256
    dd 0xbfc50000    ; 01558: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 0155c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe842000    ; 01560: s_and_saveexec_b32 s4, s0
    dd 0xbfa50006    ; 01564: s_cbranch_execz 6
    dd 0xbf88ff83    ; 01568: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e080280    ; 0156c: v_mov_b32_e32 v4, 0
    dd 0xbf880f9f    ; 01570: s_wait_alu depctr_va_vdst(0)
    dd 0xee060002, 0x02800000, 0x00000804    ; 01574: global_store_b8 v4, v5, s[2:3] offset:8
    dd 0xbfc50000    ; 01580: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 01584: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 01588: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8e2110a, 0x04000290    ; 0158c: v_dual_mul_f32 v4, v10, v8 :: v_dual_lshlrev_b32 v1, 16, v1
    dd 0x8b047e10    ; 01594: s_and_b32 s4, s16, exec_lo
    dd 0xbf870091    ; 01598: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10020304    ; 0159c: v_mul_f32_e32 v1, v4, v1
    dd 0xd6100004, 0x02052101    ; 015a0: v_bfe_u32 v4, v1, 16, 1
    dd 0xbf870001    ; 015a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6550004, 0x03fe0901, 0x00007fff    ; 015ac: v_add3_u32 v4, v1, v4, 0x7fff
    dd 0xbf880f9f    ; 015b8: s_wait_alu depctr_va_vdst(0)
    dd 0xee09407c, 0x02000000, 0x00030006    ; 015bc: global_store_d16_hi_b16 v[6:7], v4, off offset:768
    dd 0x360208ff, 0xffff0000    ; 015c8: v_and_b32_e32 v1, 0xffff0000, v4
    dd 0xbfa10018    ; 015d0: s_cbranch_scc0 24
    dd 0xbf88ff83    ; 015d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700b1    ; 015d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x10081efa, 0xff08b101    ; 015dc: v_mul_f32_dpp v4, v1, v15 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xcf0d210e, 0x00010081, 0x05400001    ; 015e4: v_dual_mul_f32 v1, v14, v1 :: v_dual_bitop2_b32 v5, 1, v0 bitop3:0x40
    dd 0xbe84007e    ; 015f0: s_mov_b32 s4, exec_lo
    dd 0x7d940a81    ; 015f4: v_cmpx_eq_u32_e32 1, v5
    dd 0x8d04047e    ; 015f8: s_xor_b32 s4, exec_lo, s4
    dd 0xbf870002    ; 015fc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x06000901    ; 01600: v_add_f32_e32 v0, v1, v4
    dd 0xbe843004    ; 01604: s_and_not1_saveexec_b32 s4, s4
    dd 0x08000901    ; 01608: v_sub_f32_e32 v0, v1, v4
    dd 0x8c7e047e    ; 0160c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf870091    ; 01610: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100001, 0x02052100    ; 01614: v_bfe_u32 v1, v0, 16, 1
    dd 0xd6550000, 0x03fe0300, 0x00007fff    ; 0161c: v_add3_u32 v0, v0, v1, 0x7fff
    dd 0xbf870001    ; 01628: s_delay_alu instid0(VALU_DEP_1)
    dd 0x360200ff, 0xffff0000    ; 0162c: v_and_b32_e32 v1, 0xffff0000, v0
    dd 0xbe8400ff, 0x7fffffff    ; 01634: s_mov_b32 s4, 0x7fffffff
    dd 0xbf88ff83    ; 0163c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870131    ; 01640: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf212080, 0x00000004, 0x04400100    ; 01644: v_dual_mov_b32 v0, 0 :: v_dual_bitop2_b32 v4, s4, v1 bitop3:0x40
    dd 0x7e003880    ; 01650: v_mov_b16_e32 v0.l, 0
    dd 0xbe8400ff, 0x76543210    ; 01654: s_mov_b32 s4, 0x76543210
    dd 0x2c0802fa, 0xff88b104    ; 0165c: v_max_num_f32_dpp v4, v4, |v1| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01664: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0808fa, 0xff084e04    ; 01668: v_max_num_f32_dpp v4, v4, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0808fa, 0xff096404    ; 01670: v_max_num_f32_dpp v4, v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01678: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0808fa, 0xff096804    ; 0167c: v_max_num_f32_dpp v4, v4, v4 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e0a0304    ; 01684: v_mov_b32_e32 v5, v4
    dd 0xbf870091    ; 01688: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd65c0005, 0x03fc0905, 0xfedcba98    ; 0168c: v_permlanex16_b32 v5, v5, s4, 0xfedcba98
    dd 0xd62a0004, 0x03fe0b04, 0x38d1b717    ; 01698: v_max3_num_f32 v4, v4, v5, 0x38d1b717
    dd 0xbf870121    ; 016a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c05, 0x0411feff, 0x43e00000    ; 016a8: v_div_scale_f32 v5, null, 0x43e00000, 0x43e00000, v4
    dd 0xd6fc6a06, 0x0411ff04, 0x43e00000    ; 016b4: v_div_scale_f32 v6, vcc_lo, v4, 0x43e00000, v4
    dd 0x7e0e5505    ; 016c0: v_rcp_f32_e32 v7, v5
    dd 0x7e000000    ; 016c4: v_nop
    dd 0xbf870095    ; 016c8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130008, 0x23ca0f05    ; 016cc: v_fma_f32 v8, -v5, v7, 1.0
    dd 0x560e0f08    ; 016d4: v_fmac_f32_e32 v7, v8, v7
    dd 0xbf870091    ; 016d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10100f06    ; 016dc: v_mul_f32_e32 v8, v6, v7
    dd 0xd6130009, 0x241a1105    ; 016e0: v_fma_f32 v9, -v5, v8, v6
    dd 0xbf870091    ; 016e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56100f09    ; 016ec: v_fmac_f32_e32 v8, v9, v7
    dd 0xd6130005, 0x241a1105    ; 016f0: v_fma_f32 v5, -v5, v8, v6
    dd 0xbf870091    ; 016f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370005, 0x04220f05    ; 016fc: v_div_fmas_f32 v5, v5, v7, v8
    dd 0xd6270004, 0x0411ff05, 0x43e00000    ; 01704: v_div_fixup_f32 v4, v5, 0x43e00000, v4
    dd 0xbf870091    ; 01710: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0808ff, 0x007fffff    ; 01714: v_add_nc_u32_e32 v4, 0x7fffff, v4
    dd 0x32080897    ; 0171c: v_lshrrev_b32_e32 v4, 23, v4
    dd 0xbf870121    ; 01720: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260a08ff, 0x000000fe    ; 01724: v_min_u32_e32 v5, 0xfe, v4
    dd 0x7c9a0880    ; 0172c: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0x02080a81    ; 01730: v_cndmask_b32_e32 v4, 1, v5, vcc_lo
    dd 0xbf870121    ; 01734: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x300a0897    ; 01738: v_lshlrev_b32_e32 v5, 23, v4
    dd 0x7c9a08ff, 0x000000fe    ; 0173c: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v4
    dd 0x4c0a0aff, 0x7f000000    ; 01744: v_sub_nc_u32_e32 v5, 0x7f000000, v5
    dd 0xbf870091    ; 0174c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0aff, 0x00400000    ; 01750: v_cndmask_b32_e32 v5, 0x400000, v5, vcc_lo
    dd 0x10020b01    ; 01758: v_mul_f32_e32 v1, v1, v5
    dd 0xbf870091    ; 0175c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6690001, 0x03fc0b01, 0x43e00000    ; 01760: v_maxmin_num_f32 v1, v1, s5, 0x43e00000
    dd 0x7e0a02fa, 0xff08b101    ; 0176c: v_mov_b32_dpp v5, v1 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01774: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690000, 0x02020b01    ; 01778: v_cvt_pk_fp8_f32 v0.l, v1, v5
    dd 0x7e0202fa, 0xff084e00    ; 01780: v_mov_b32_dpp v1, v0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe842001    ; 01788: s_and_saveexec_b32 s4, s1
    dd 0xbfa50009    ; 0178c: s_cbranch_execz 9
    dd 0xbf870091    ; 01790: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30020290    ; 01794: v_lshlrev_b32_e32 v1, 16, v1
    dd 0xd6570000, 0x0405ff00, 0x0000ffff    ; 01798: v_and_or_b32 v0, v0, 0xffff, v1
    dd 0xbf880f9f    ; 017a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x00000000, 0x00018002    ; 017a8: global_store_b32 v[2:3], v0, off offset:384
    dd 0xbfc50000    ; 017b4: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 017b8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe812000    ; 017bc: s_and_saveexec_b32 s1, s0
    dd 0xbfa50006    ; 017c0: s_cbranch_execz 6
    dd 0xbf88ff83    ; 017c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000280    ; 017c8: v_mov_b32_e32 v0, 0
    dd 0xbf880f9f    ; 017cc: s_wait_alu depctr_va_vdst(0)
    dd 0xee060002, 0x02000000, 0x00000c00    ; 017d0: global_store_b8 v0, v4, s[2:3] offset:12
    dd 0xbfb00000    ; 017dc: s_endpgm
