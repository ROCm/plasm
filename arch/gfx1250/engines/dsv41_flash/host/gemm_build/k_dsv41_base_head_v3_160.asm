; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; Draft LM head, up to 160 rows per workgroup of 512 threads. Arguments of k_dsv41_base_head.
; LDS 270336 B, kernarg 32 B, code 15492 B.
bits 64

    db 0x00, 0x20, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x20, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xa0, 0x07, 0x00, 0x00
    db 0x0e, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xf4100500, 0xf8000018    ; 00024: s_load_b32 s20, s[0:1], 0x18 nv
    dd 0xbfc70000    ; 0002c: s_wait_kmcnt 0x0
    dd 0x8102ff14, 0xfffffbff    ; 00030: s_add_co_i32 s2, s20, 0xfffffbff
    dd 0xbf870009    ; 00038: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0aff02, 0xfffffc00    ; 0003c: s_cmp_lt_u32 s2, 0xfffffc00
    dd 0xbfa20ee1    ; 00044: s_cbranch_scc1 3809
    dd 0x8102ff14, 0x0000009f    ; 00048: s_add_co_i32 s2, s20, 0x9f
    dd 0x8b058f72    ; 00050: s_and_b32 s5, ttmp6, 15
    dd 0x9304ff72, 0x0004000c    ; 00054: s_bfe_u32 s4, ttmp6, 0x4000c
    dd 0xbe830080    ; 0005c: s_mov_b32 s3, 0
    dd 0xb886199c    ; 00060: s_getreg_b32 s6, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x8b02ff02, 0x0000ffff    ; 00064: s_and_b32 s2, s2, 0xffff
    dd 0x81048104    ; 0006c: s_add_co_i32 s4, s4, 1
    dd 0x9602ff02, 0x0000cccd    ; 00070: s_mul_i32 s2, s2, 0xcccd
    dd 0x96070475    ; 00078: s_mul_i32 s7, ttmp9, s4
    dd 0x85049702    ; 0007c: s_lshr_b32 s4, s2, 23
    dd 0x81050705    ; 00080: s_add_co_i32 s5, s5, s7
    dd 0xbf068006    ; 00084: s_cmp_eq_u32 s6, 0
    dd 0xbe826504    ; 00088: s_cvt_f32_u32 s2, s4
    dd 0x98050575    ; 0008c: s_cselect_b32 s5, ttmp9, s5
    dd 0x81860480    ; 00090: s_sub_co_i32 s6, 0, s4
    dd 0xbf870299    ; 00094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 00098: v_s_rcp_f32 s2, s2
    dd 0xa202ff02, 0x4f7ffffe    ; 000a0: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 000a8: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 000ac: s_cvt_u32_f32 s2, s2
    dd 0x96060206    ; 000b0: s_mul_i32 s6, s6, s2
    dd 0xbf870499    ; 000b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96860602    ; 000b8: s_mul_hi_u32 s6, s2, s6
    dd 0x81020602    ; 000bc: s_add_co_i32 s2, s2, s6
    dd 0xbf870499    ; 000c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96820205    ; 000c4: s_mul_hi_u32 s2, s5, s2
    dd 0x96060402    ; 000c8: s_mul_i32 s6, s2, s4
    dd 0x81078102    ; 000cc: s_add_co_i32 s7, s2, 1
    dd 0x81860605    ; 000d0: s_sub_co_i32 s6, s5, s6
    dd 0xbf870009    ; 000d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81880406    ; 000d8: s_sub_co_i32 s8, s6, s4
    dd 0xbf090406    ; 000dc: s_cmp_ge_u32 s6, s4
    dd 0x98020207    ; 000e0: s_cselect_b32 s2, s7, s2
    dd 0x98060608    ; 000e4: s_cselect_b32 s6, s8, s6
    dd 0x81078102    ; 000e8: s_add_co_i32 s7, s2, 1
    dd 0xbf090406    ; 000ec: s_cmp_ge_u32 s6, s4
    dd 0x98150207    ; 000f0: s_cselect_b32 s21, s7, s2
    dd 0xbf870009    ; 000f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf08ff15, 0x000001f8    ; 000f8: s_cmp_gt_u32 s21, 0x1f8
    dd 0xbfa20eb2    ; 00100: s_cbranch_scc1 3762
    dd 0xbf850001    ; 00104: s_clause 0x1
    dd 0xf4104200, 0xf8000000    ; 00108: s_load_b128 s[8:11], s[0:1], 0x0 nv
    dd 0xf4102400, 0xf8000010    ; 00110: s_load_b64 s[16:17], s[0:1], 0x10 nv
    dd 0x9602ff15, 0x00050000    ; 00118: s_mul_i32 s2, s21, 0x50000
    dd 0x7e320500    ; 00120: v_readfirstlane_b32 s25, v0
    dd 0xbfc50000    ; 00124: s_wait_xcnt 0x0
    dd 0x84808102    ; 00128: s_lshl_b64 s[0:1], s[2:3], 1
    dd 0x851a8519    ; 0012c: s_lshr_b32 s26, s25, 5
    dd 0xbf870009    ; 00130: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf06801a    ; 00134: s_cmp_eq_u32 s26, 0
    dd 0x981680c1    ; 00138: s_cselect_b32 s22, -1, 0
    dd 0xbf07801a    ; 0013c: s_cmp_lg_u32 s26, 0
    dd 0xbfc70000    ; 00140: s_wait_kmcnt 0x0
    dd 0xa992000a    ; 00144: s_add_nc_u64 s[18:19], s[10:11], s[0:1]
    dd 0xbfa20035    ; 00148: s_cbranch_scc1 53
    dd 0x8b03ff13, 0x01ffffff    ; 0014c: s_and_b32 s3, s19, 0x1ffffff
    dd 0xbe810080    ; 00154: s_mov_b32 s1, 0
    dd 0xbe800081    ; 00158: s_mov_b32 s0, 1
    dd 0xb0291400    ; 0015c: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 00160: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 00164: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 0016c: s_mov_b32 s38, 0x400000
    dd 0xbea504a8    ; 00174: s_brev_b32 s37, 40
    dd 0xbea400ff, 0x07910000    ; 00178: s_mov_b32 s36, 0x7910000
    dd 0xa98eff12, 0x00000200    ; 00180: s_add_nc_u64 s[14:15], s[18:19], 0x200
    dd 0xbe8d00ff, 0x00008400    ; 00188: s_mov_b32 s13, 0x8400
    dd 0xa99eff12, 0x00000400    ; 00190: s_add_nc_u64 s[30:31], s[18:19], 0x400
    dd 0xbe820012    ; 00198: s_mov_b32 s2, s18
    dd 0xbe9d00ff, 0x00010800    ; 0019c: s_mov_b32 s29, 0x10800
    dd 0xbeaa0001    ; 001a4: s_mov_b32 s42, s1
    dd 0xbe83129f    ; 001a8: s_bitset1_b32 s3, 31
    dd 0xbeab0001    ; 001ac: s_mov_b32 s43, s1
    dd 0x8b06ff0f, 0x01ffffff    ; 001b0: s_and_b32 s6, s15, 0x1ffffff
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 001b8: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 001c4: v_nop
    dd 0xbe8c0000    ; 001c8: s_mov_b32 s12, s0
    dd 0x8b02ff1f, 0x01ffffff    ; 001cc: s_and_b32 s2, s31, 0x1ffffff
    dd 0xbe9c0000    ; 001d4: s_mov_b32 s28, s0
    dd 0x8c0fff06, 0x80000000    ; 001d8: s_or_b32 s15, s6, 0x80000000
    dd 0xbea500ff, 0x13000000    ; 001e0: s_mov_b32 s37, 0x13000000
    dd 0x8c1fff02, 0x80000000    ; 001e8: s_or_b32 s31, s2, 0x80000000
    dd 0xbfcb000a    ; 001f0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c240c    ; 001f4: tensor_load_to_lds s[12:15], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 00200: v_nop
    dd 0xbea500ff, 0x12000000    ; 00204: s_mov_b32 s37, 0x12000000
    dd 0xbfcb000a    ; 0020c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c241c    ; 00210: tensor_load_to_lds s[28:31], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 0021c: v_nop
    dd 0x96000415    ; 00220: s_mul_i32 s0, s21, s4
    dd 0xb00400a0    ; 00224: s_movk_i32 s4, 0xa0
    dd 0xbe8b0080    ; 00228: s_mov_b32 s11, 0
    dd 0xbe8c0081    ; 0022c: s_mov_b32 s12, 1
    dd 0x81800005    ; 00230: s_sub_co_i32 s0, s5, s0
    dd 0xbf870499    ; 00234: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x960aff00, 0x000000a0    ; 00238: s_mul_i32 s10, s0, 0xa0
    dd 0xaa80ff0a, 0x00002800    ; 00240: s_mul_u64 s[0:1], s[10:11], 0x2800
    dd 0x8a820a14    ; 00248: s_max_u32 s2, s20, s10
    dd 0xbf870499    ; 0024c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81820a02    ; 00250: s_sub_co_i32 s2, s2, s10
    dd 0x8998ff02, 0x000000a0    ; 00254: s_min_u32 s24, s2, 0xa0
    dd 0xa9880008    ; 0025c: s_add_nc_u64 s[8:9], s[8:9], s[0:1]
    dd 0xbf06811a    ; 00260: s_cmp_eq_u32 s26, 1
    dd 0x981780c1    ; 00264: s_cselect_b32 s23, -1, 0
    dd 0xbf07811a    ; 00268: s_cmp_lg_u32 s26, 1
    dd 0xbfa10e59    ; 0026c: s_cbranch_scc0 3673
    dd 0x8b007e16    ; 00270: s_and_b32 s0, s22, exec_lo
    dd 0xbfa20e7f    ; 00274: s_cbranch_scc1 3711
    dd 0x8b007e17    ; 00278: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 0027c: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 00280: s_wait_tensorcnt 0x1
    dd 0xbe804ec1    ; 00284: s_barrier_signal -1
    dd 0x374c008f    ; 00288: v_and_b32_e32 v166, 15, v0
    dd 0x8b04871a    ; 0028c: s_and_b32 s4, s26, 7
    dd 0x30020081    ; 00290: v_lshlrev_b32_e32 v1, 1, v0
    dd 0x85058819    ; 00294: s_lshr_b32 s5, s25, 8
    dd 0x84008604    ; 00298: s_lshl_b32 s0, s4, 6
    dd 0x9601ff05, 0x0000a500    ; 0029c: s_mul_i32 s1, s5, 0xa500
    dd 0x8b027e16    ; 002a4: s_and_b32 s2, s22, exec_lo
    dd 0xd6570001, 0x00014101    ; 002a8: v_and_or_b32 v1, v1, 32, s0
    dd 0xbf8700a1    ; 002b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd60b00a2, 0x0405ffa6, 0x00000210    ; 002b4: v_mad_u32_u24 v162, v166, 0x210, v1
    dd 0xbf94ffff    ; 002c0: s_barrier_wait 0xffff
    dd 0x7e2403a2    ; 002c4: v_mov_b32_e32 v18, v162
    dd 0xd6550001, 0x0689fe01, 0x00018c00    ; 002c8: v_add3_u32 v1, s1, 0x18c00, v162
    dd 0xbf880f9f    ; 002d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0x06000012    ; 002d8: ds_load_b128 v[6:9], v18 offset:16
    dd 0xdbfc0000, 0x02000012    ; 002e0: ds_load_b128 v[2:5], v18
    dd 0xdbfc2110, 0x0e000012    ; 002e8: ds_load_b128 v[14:17], v18 offset:8464
    dd 0xdbfc2100, 0x0a000012    ; 002f0: ds_load_b128 v[10:13], v18 offset:8448
    dd 0xdbfc4210, 0xac000012    ; 002f8: ds_load_b128 v[172:175], v18 offset:16912
    dd 0xdbfc4200, 0xa8000012    ; 00300: ds_load_b128 v[168:171], v18 offset:16896
    dd 0xdbfc6310, 0xb4000012    ; 00308: ds_load_b128 v[180:183], v18 offset:25360
    dd 0xdbfc6300, 0xb0000012    ; 00310: ds_load_b128 v[176:179], v18 offset:25344
    dd 0x7e540301    ; 00318: v_mov_b32_e32 v42, v1
    dd 0xbf880f9f    ; 0031c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0x1600002a    ; 00320: ds_load_b128 v[22:25], v42 offset:16
    dd 0xbf88ff87    ; 00328: s_wait_alu depctr_vm_vsrc(1)
    dd 0xdbfc0000, 0x1200002a    ; 0032c: ds_load_b128 v[18:21], v42
    dd 0xdbfc2110, 0x1e00002a    ; 00334: ds_load_b128 v[30:33], v42 offset:8464
    dd 0xdbfc2100, 0x1a00002a    ; 0033c: ds_load_b128 v[26:29], v42 offset:8448
    dd 0xdbfc4210, 0x2600002a    ; 00344: ds_load_b128 v[38:41], v42 offset:16912
    dd 0xdbfc4200, 0x2200002a    ; 0034c: ds_load_b128 v[34:37], v42 offset:16896
    dd 0xdbfc6310, 0xbc00002a    ; 00354: ds_load_b128 v[188:191], v42 offset:25360
    dd 0xdbfc6300, 0xb800002a    ; 0035c: ds_load_b128 v[184:187], v42 offset:25344
    dd 0xdbfc8410, 0xc400002a    ; 00364: ds_load_b128 v[196:199], v42 offset:33808
    dd 0xdbfc8400, 0xc000002a    ; 0036c: ds_load_b128 v[192:195], v42 offset:33792
    dd 0xbfc60008    ; 00374: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1a020512    ; 00378: v_wmma_f32_16x16x32_bf16 v[130:137], v[18:25], v[2:9], 0
    dd 0xcc62009a, 0x1a021512    ; 00380: v_wmma_f32_16x16x32_bf16 v[154:161], v[18:25], v[10:17], 0
    dd 0xcc620092, 0x1a035112    ; 00388: v_wmma_f32_16x16x32_bf16 v[146:153], v[18:25], v[168:175], 0
    dd 0xcc62008a, 0x1a036112    ; 00390: v_wmma_f32_16x16x32_bf16 v[138:145], v[18:25], v[176:183], 0
    dd 0xbfc60006    ; 00398: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1a02051a    ; 0039c: v_wmma_f32_16x16x32_bf16 v[122:129], v[26:33], v[2:9], 0
    dd 0xcc620072, 0x1a02151a    ; 003a4: v_wmma_f32_16x16x32_bf16 v[114:121], v[26:33], v[10:17], 0
    dd 0xcc62006a, 0x1a03511a    ; 003ac: v_wmma_f32_16x16x32_bf16 v[106:113], v[26:33], v[168:175], 0
    dd 0xcc620062, 0x1a03611a    ; 003b4: v_wmma_f32_16x16x32_bf16 v[98:105], v[26:33], v[176:183], 0
    dd 0xbfc60004    ; 003bc: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1a020522    ; 003c0: v_wmma_f32_16x16x32_bf16 v[90:97], v[34:41], v[2:9], 0
    dd 0xcc620052, 0x1a021522    ; 003c8: v_wmma_f32_16x16x32_bf16 v[82:89], v[34:41], v[10:17], 0
    dd 0xcc62004a, 0x1a035122    ; 003d0: v_wmma_f32_16x16x32_bf16 v[74:81], v[34:41], v[168:175], 0
    dd 0xcc620042, 0x1a036122    ; 003d8: v_wmma_f32_16x16x32_bf16 v[66:73], v[34:41], v[176:183], 0
    dd 0xbfc60002    ; 003e0: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1a0205b8    ; 003e4: v_wmma_f32_16x16x32_bf16 v[58:65], v[184:191], v[2:9], 0
    dd 0xcc620032, 0x1a0215b8    ; 003ec: v_wmma_f32_16x16x32_bf16 v[50:57], v[184:191], v[10:17], 0
    dd 0xbf88ff83    ; 003f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc62002a, 0x1a0351b8    ; 003f8: v_wmma_f32_16x16x32_bf16 v[42:49], v[184:191], v[168:175], 0
    dd 0xcc620022, 0x1a0361b8    ; 00400: v_wmma_f32_16x16x32_bf16 v[34:41], v[184:191], v[176:183], 0
    dd 0xbfc60000    ; 00408: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1a0205c0    ; 0040c: v_wmma_f32_16x16x32_bf16 v[26:33], v[192:199], v[2:9], 0
    dd 0xcc620012, 0x1a0215c0    ; 00414: v_wmma_f32_16x16x32_bf16 v[18:25], v[192:199], v[10:17], 0
    dd 0xcc62000a, 0x1a0351c0    ; 0041c: v_wmma_f32_16x16x32_bf16 v[10:17], v[192:199], v[168:175], 0
    dd 0xcc620002, 0x1a0361c0    ; 00424: v_wmma_f32_16x16x32_bf16 v[2:9], v[192:199], v[176:183], 0
    dd 0xbfa10001    ; 0042c: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 00430: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 00434: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 00438: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 0043c: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00440: s_barrier_signal -1
    dd 0x8b007e16    ; 00444: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 00448: s_barrier_wait 0xffff
    dd 0xbfa10018    ; 0044c: s_cbranch_scc0 24
    dd 0xa982ff12, 0x00000600    ; 00450: s_add_nc_u64 s[2:3], s[18:19], 0x600
    dd 0xbe810080    ; 00458: s_mov_b32 s1, 0
    dd 0xbe800081    ; 0045c: s_mov_b32 s0, 1
    dd 0xb0291400    ; 00460: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 00464: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 00468: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 00470: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x11000000    ; 00478: s_mov_b32 s37, 0x11000000
    dd 0xbea400ff, 0x07910000    ; 00480: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 00488: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeaa0001    ; 00490: s_mov_b32 s42, s1
    dd 0xbe83129f    ; 00494: s_bitset1_b32 s3, 31
    dd 0xbeab0001    ; 00498: s_mov_b32 s43, s1
    dd 0xbfcb000a    ; 0049c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 004a0: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 004ac: v_nop
    dd 0x8b007e17    ; 004b0: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 004b4: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 004b8: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00000400    ; 004bc: s_add_nc_u64 s[2:3], s[8:9], 0x400
    dd 0xbe8100ff, 0x00018c00    ; 004c4: s_mov_b32 s1, 0x18c00
    dd 0x84269018    ; 004cc: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 004d0: s_mov_b32 s42, 0
    dd 0xb0291400    ; 004d4: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 004d8: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 004dc: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x12000000    ; 004e4: s_mov_b32 s37, 0x12000000
    dd 0xbea400ff, 0x07910000    ; 004ec: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 004f4: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 004fc: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 00500: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 00504: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 00508: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 00514: v_nop
    dd 0x4b4944ff, 0x00008400    ; 00518: v_add_nc_u32_e32 v164, 0x8400, v162
    dd 0x4b4602ff, 0x00014a00    ; 00520: v_add_nc_u32_e32 v163, 0x14a00, v1
    dd 0x8b007e16    ; 00528: s_and_b32 s0, s22, exec_lo
    dd 0xbf870001    ; 0052c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf2081a4, 0x000001a3, 0xa70000a5    ; 00530: v_dual_mov_b32 v165, v164 :: v_dual_mov_b32 v167, v163
    dd 0xbf880f9f    ; 0053c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a5    ; 00540: ds_load_b128 v[172:175], v165 offset:16
    dd 0xdbfc0000, 0xa80000a5    ; 00548: ds_load_b128 v[168:171], v165
    dd 0xdbfc2110, 0xb40000a5    ; 00550: ds_load_b128 v[180:183], v165 offset:8464
    dd 0xdbfc2100, 0xb00000a5    ; 00558: ds_load_b128 v[176:179], v165 offset:8448
    dd 0xdbfc4210, 0xbc0000a5    ; 00560: ds_load_b128 v[188:191], v165 offset:16912
    dd 0xdbfc4200, 0xb80000a5    ; 00568: ds_load_b128 v[184:187], v165 offset:16896
    dd 0xdbfc6310, 0xc40000a5    ; 00570: ds_load_b128 v[196:199], v165 offset:25360
    dd 0xdbfc6300, 0xc00000a5    ; 00578: ds_load_b128 v[192:195], v165 offset:25344
    dd 0xdbfc0010, 0xcc0000a7    ; 00580: ds_load_b128 v[204:207], v167 offset:16
    dd 0xdbfc0000, 0xc80000a7    ; 00588: ds_load_b128 v[200:203], v167
    dd 0xdbfc2110, 0xd40000a7    ; 00590: ds_load_b128 v[212:215], v167 offset:8464
    dd 0xdbfc2100, 0xd00000a7    ; 00598: ds_load_b128 v[208:211], v167 offset:8448
    dd 0xdbfc4210, 0xdc0000a7    ; 005a0: ds_load_b128 v[220:223], v167 offset:16912
    dd 0xdbfc4200, 0xd80000a7    ; 005a8: ds_load_b128 v[216:219], v167 offset:16896
    dd 0xdbfc6310, 0xe40000a7    ; 005b0: ds_load_b128 v[228:231], v167 offset:25360
    dd 0xdbfc6300, 0xe00000a7    ; 005b8: ds_load_b128 v[224:227], v167 offset:25344
    dd 0xdbfc8410, 0xec0000a7    ; 005c0: ds_load_b128 v[236:239], v167 offset:33808
    dd 0xdbfc8400, 0xe80000a7    ; 005c8: ds_load_b128 v[232:235], v167 offset:33792
    dd 0xbfc60008    ; 005d0: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 005d4: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 005dc: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 005e4: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 005ec: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 005f4: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 005f8: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 00600: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 00608: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 00610: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 00618: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 0061c: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 00624: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 0062c: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 00634: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 0063c: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 00640: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 00648: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 00650: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 00658: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 00660: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 00664: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 0066c: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 00674: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 0067c: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 00684: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 00688: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 0068c: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 00690: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 00694: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00698: s_barrier_signal -1
    dd 0x8b007e16    ; 0069c: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 006a0: s_barrier_wait 0xffff
    dd 0xbfa10018    ; 006a4: s_cbranch_scc0 24
    dd 0xa982ff12, 0x00000800    ; 006a8: s_add_nc_u64 s[2:3], s[18:19], 0x800
    dd 0xbe8100ff, 0x00008400    ; 006b0: s_mov_b32 s1, 0x8400
    dd 0xbe800081    ; 006b8: s_mov_b32 s0, 1
    dd 0xbeaa0080    ; 006bc: s_mov_b32 s42, 0
    dd 0xb0291400    ; 006c0: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 006c4: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 006c8: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 006d0: s_mov_b32 s38, 0x400000
    dd 0xbea50488    ; 006d8: s_brev_b32 s37, 8
    dd 0xbea400ff, 0x07910000    ; 006dc: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 006e4: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 006ec: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 006f0: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 006f4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 006f8: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 00704: v_nop
    dd 0x8b007e17    ; 00708: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 0070c: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 00710: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00000600    ; 00714: s_add_nc_u64 s[2:3], s[8:9], 0x600
    dd 0xbe8100ff, 0x0002d600    ; 0071c: s_mov_b32 s1, 0x2d600
    dd 0x84269018    ; 00724: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 00728: s_mov_b32 s42, 0
    dd 0xb0291400    ; 0072c: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 00730: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 00734: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x11000000    ; 0073c: s_mov_b32 s37, 0x11000000
    dd 0xbea400ff, 0x07910000    ; 00744: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 0074c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 00754: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 00758: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 0075c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 00760: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 0076c: v_nop
    dd 0xbe8000ff, 0x00010800    ; 00770: s_mov_b32 s0, 0x10800
    dd 0xbf88ff83    ; 00778: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf210101, 0x00000000, 0xa500a2a7    ; 0077c: v_dual_mov_b32 v167, v1 :: v_dual_add_nc_u32 v165, s0, v162
    dd 0x8b007e16    ; 00788: s_and_b32 s0, s22, exec_lo
    dd 0xbf880f9f    ; 0078c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 00790: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 00798: ds_load_b128 v[168:171], v167
    dd 0xdbfc2100, 0xb00000a7    ; 007a0: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc2110, 0xb40000a7    ; 007a8: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc4200, 0xb80000a7    ; 007b0: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc4210, 0xbc0000a7    ; 007b8: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc6300, 0xc00000a7    ; 007c0: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc6310, 0xc40000a7    ; 007c8: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc8400, 0xc80000a7    ; 007d0: ds_load_b128 v[200:203], v167 offset:33792
    dd 0xdbfc8410, 0xcc0000a7    ; 007d8: ds_load_b128 v[204:207], v167 offset:33808
    dd 0xbf88ff83    ; 007e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7f4e03a5    ; 007e4: v_mov_b32_e32 v167, v165
    dd 0xbf880f9f    ; 007e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xd40000a7    ; 007ec: ds_load_b128 v[212:215], v167 offset:16
    dd 0xdbfc0000, 0xd00000a7    ; 007f4: ds_load_b128 v[208:211], v167
    dd 0xdbfc2100, 0xd80000a7    ; 007fc: ds_load_b128 v[216:219], v167 offset:8448
    dd 0xdbfc2110, 0xdc0000a7    ; 00804: ds_load_b128 v[220:223], v167 offset:8464
    dd 0xdbfc4200, 0xe00000a7    ; 0080c: ds_load_b128 v[224:227], v167 offset:16896
    dd 0xdbfc4210, 0xe40000a7    ; 00814: ds_load_b128 v[228:231], v167 offset:16912
    dd 0xdbfc6300, 0xe80000a7    ; 0081c: ds_load_b128 v[232:235], v167 offset:25344
    dd 0xdbfc6310, 0xec0000a7    ; 00824: ds_load_b128 v[236:239], v167 offset:25360
    dd 0xbfc60006    ; 0082c: s_wait_dscnt 0x6
    dd 0xcc620082, 0x1e0ba1a8    ; 00830: v_wmma_f32_16x16x32_bf16 v[130:137], v[168:175], v[208:215], v[130:137]
    dd 0xbfc60004    ; 00838: s_wait_dscnt 0x4
    dd 0xcc62009a, 0x1e6bb1a8    ; 0083c: v_wmma_f32_16x16x32_bf16 v[154:161], v[168:175], v[216:223], v[154:161]
    dd 0xbfc60002    ; 00844: s_wait_dscnt 0x2
    dd 0xcc620092, 0x1e4bc1a8    ; 00848: v_wmma_f32_16x16x32_bf16 v[146:153], v[168:175], v[224:231], v[146:153]
    dd 0xbfc60000    ; 00850: s_wait_dscnt 0x0
    dd 0xcc62008a, 0x1e2bd1a8    ; 00854: v_wmma_f32_16x16x32_bf16 v[138:145], v[168:175], v[232:239], v[138:145]
    dd 0xcc62007a, 0x1deba1b0    ; 0085c: v_wmma_f32_16x16x32_bf16 v[122:129], v[176:183], v[208:215], v[122:129]
    dd 0xcc620072, 0x1dcbb1b0    ; 00864: v_wmma_f32_16x16x32_bf16 v[114:121], v[176:183], v[216:223], v[114:121]
    dd 0xcc62006a, 0x1dabc1b0    ; 0086c: v_wmma_f32_16x16x32_bf16 v[106:113], v[176:183], v[224:231], v[106:113]
    dd 0xcc620062, 0x1d8bd1b0    ; 00874: v_wmma_f32_16x16x32_bf16 v[98:105], v[176:183], v[232:239], v[98:105]
    dd 0xcc62005a, 0x1d6ba1b8    ; 0087c: v_wmma_f32_16x16x32_bf16 v[90:97], v[184:191], v[208:215], v[90:97]
    dd 0xcc620052, 0x1d4bb1b8    ; 00884: v_wmma_f32_16x16x32_bf16 v[82:89], v[184:191], v[216:223], v[82:89]
    dd 0xcc62004a, 0x1d2bc1b8    ; 0088c: v_wmma_f32_16x16x32_bf16 v[74:81], v[184:191], v[224:231], v[74:81]
    dd 0xcc620042, 0x1d0bd1b8    ; 00894: v_wmma_f32_16x16x32_bf16 v[66:73], v[184:191], v[232:239], v[66:73]
    dd 0xcc62003a, 0x1ceba1c0    ; 0089c: v_wmma_f32_16x16x32_bf16 v[58:65], v[192:199], v[208:215], v[58:65]
    dd 0xcc620032, 0x1ccbb1c0    ; 008a4: v_wmma_f32_16x16x32_bf16 v[50:57], v[192:199], v[216:223], v[50:57]
    dd 0xcc62002a, 0x1cabc1c0    ; 008ac: v_wmma_f32_16x16x32_bf16 v[42:49], v[192:199], v[224:231], v[42:49]
    dd 0xcc620022, 0x1c8bd1c0    ; 008b4: v_wmma_f32_16x16x32_bf16 v[34:41], v[192:199], v[232:239], v[34:41]
    dd 0xcc62001a, 0x1c6ba1c8    ; 008bc: v_wmma_f32_16x16x32_bf16 v[26:33], v[200:207], v[208:215], v[26:33]
    dd 0xcc620012, 0x1c4bb1c8    ; 008c4: v_wmma_f32_16x16x32_bf16 v[18:25], v[200:207], v[216:223], v[18:25]
    dd 0xcc62000a, 0x1c2bc1c8    ; 008cc: v_wmma_f32_16x16x32_bf16 v[10:17], v[200:207], v[224:231], v[10:17]
    dd 0xcc620002, 0x1c0bd1c8    ; 008d4: v_wmma_f32_16x16x32_bf16 v[2:9], v[200:207], v[232:239], v[2:9]
    dd 0xbfa10001    ; 008dc: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 008e0: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 008e4: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 008e8: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 008ec: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 008f0: s_barrier_signal -1
    dd 0x8b007e16    ; 008f4: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 008f8: s_barrier_wait 0xffff
    dd 0xbfa10019    ; 008fc: s_cbranch_scc0 25
    dd 0xa982ff12, 0x00000a00    ; 00900: s_add_nc_u64 s[2:3], s[18:19], 0xa00
    dd 0xbe8100ff, 0x00010800    ; 00908: s_mov_b32 s1, 0x10800
    dd 0xbe800081    ; 00910: s_mov_b32 s0, 1
    dd 0xbeaa0080    ; 00914: s_mov_b32 s42, 0
    dd 0xb0291400    ; 00918: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 0091c: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 00920: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 00928: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x0f000000    ; 00930: s_mov_b32 s37, 0xf000000
    dd 0xbea400ff, 0x07910000    ; 00938: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 00940: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 00948: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 0094c: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 00950: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 00954: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 00960: v_nop
    dd 0x8b007e17    ; 00964: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 00968: s_mov_b32 s0, 1
    dd 0xbfa10016    ; 0096c: s_cbranch_scc0 22
    dd 0xa982ff08, 0x00000800    ; 00970: s_add_nc_u64 s[2:3], s[8:9], 0x800
    dd 0xbe8100ff, 0x00018c00    ; 00978: s_mov_b32 s1, 0x18c00
    dd 0x84269018    ; 00980: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 00984: s_mov_b32 s42, 0
    dd 0xb0291400    ; 00988: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 0098c: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 00990: s_mov_b32 s39, 0x1000000
    dd 0xbea50488    ; 00998: s_brev_b32 s37, 8
    dd 0xbea400ff, 0x07910000    ; 0099c: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 009a4: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 009ac: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 009b0: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 009b4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 009b8: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 009c4: v_nop
    dd 0xbf88ff83    ; 009c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7f4e03a2    ; 009cc: v_mov_b32_e32 v167, v162
    dd 0x8b007e16    ; 009d0: s_and_b32 s0, s22, exec_lo
    dd 0x7e000000    ; 009d4: v_nop
    dd 0x7e000000    ; 009d8: v_nop
    dd 0x7e000000    ; 009dc: v_nop
    dd 0x7fd003a3    ; 009e0: v_mov_b32_e32 v232, v163
    dd 0xbf880f9f    ; 009e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 009e8: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 009f0: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 009f8: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 00a00: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 00a08: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 00a10: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 00a18: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 00a20: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 00a28: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 00a30: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 00a38: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 00a40: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 00a48: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 00a50: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 00a58: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 00a60: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 00a68: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 00a70: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 00a74: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 00a7c: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 00a80: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 00a88: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 00a90: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 00a98: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 00aa0: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 00aa4: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 00aac: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 00ab4: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 00abc: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 00ac4: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 00ac8: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 00ad0: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 00ad8: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 00ae0: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 00ae8: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 00aec: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 00af4: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 00afc: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 00b04: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 00b0c: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 00b10: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 00b18: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 00b20: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 00b28: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 00b30: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 00b34: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 00b38: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 00b3c: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 00b40: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00b44: s_barrier_signal -1
    dd 0x8b007e16    ; 00b48: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 00b4c: s_barrier_wait 0xffff
    dd 0xbfa10018    ; 00b50: s_cbranch_scc0 24
    dd 0xa982ff12, 0x00000c00    ; 00b54: s_add_nc_u64 s[2:3], s[18:19], 0xc00
    dd 0xbe810080    ; 00b5c: s_mov_b32 s1, 0
    dd 0xbe800081    ; 00b60: s_mov_b32 s0, 1
    dd 0xb0291400    ; 00b64: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 00b68: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 00b6c: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 00b74: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x0e000000    ; 00b7c: s_mov_b32 s37, 0xe000000
    dd 0xbea400ff, 0x07910000    ; 00b84: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 00b8c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeaa0001    ; 00b94: s_mov_b32 s42, s1
    dd 0xbe83129f    ; 00b98: s_bitset1_b32 s3, 31
    dd 0xbeab0001    ; 00b9c: s_mov_b32 s43, s1
    dd 0xbfcb000a    ; 00ba0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 00ba4: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 00bb0: v_nop
    dd 0x8b007e17    ; 00bb4: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 00bb8: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 00bbc: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00000a00    ; 00bc0: s_add_nc_u64 s[2:3], s[8:9], 0xa00
    dd 0xbe8100ff, 0x0002d600    ; 00bc8: s_mov_b32 s1, 0x2d600
    dd 0x84269018    ; 00bd0: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 00bd4: s_mov_b32 s42, 0
    dd 0xb0291400    ; 00bd8: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 00bdc: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 00be0: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x0f000000    ; 00be8: s_mov_b32 s37, 0xf000000
    dd 0xbea400ff, 0x07910000    ; 00bf0: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 00bf8: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 00c00: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 00c04: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 00c08: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 00c0c: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 00c18: v_nop
    dd 0x7f4e03a4    ; 00c1c: v_mov_b32_e32 v167, v164
    dd 0x8b007e16    ; 00c20: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 00c24: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 00c28: v_nop
    dd 0x7e000000    ; 00c2c: v_nop
    dd 0x7e000000    ; 00c30: v_nop
    dd 0x7fd00301    ; 00c34: v_mov_b32_e32 v232, v1
    dd 0xbf880f9f    ; 00c38: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 00c3c: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 00c44: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 00c4c: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 00c54: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 00c5c: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 00c64: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 00c6c: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 00c74: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 00c7c: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 00c84: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 00c8c: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 00c94: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 00c9c: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 00ca4: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 00cac: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 00cb4: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 00cbc: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 00cc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 00cc8: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 00cd0: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 00cd4: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 00cdc: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 00ce4: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 00cec: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 00cf4: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 00cf8: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 00d00: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 00d08: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 00d10: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 00d18: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 00d1c: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 00d24: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 00d2c: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 00d34: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 00d3c: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 00d40: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 00d48: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 00d50: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 00d58: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 00d60: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 00d64: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 00d6c: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 00d74: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 00d7c: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 00d84: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 00d88: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 00d8c: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 00d90: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 00d94: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00d98: s_barrier_signal -1
    dd 0x8b007e16    ; 00d9c: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 00da0: s_barrier_wait 0xffff
    dd 0xbfa10019    ; 00da4: s_cbranch_scc0 25
    dd 0xa982ff12, 0x00000e00    ; 00da8: s_add_nc_u64 s[2:3], s[18:19], 0xe00
    dd 0xbe8100ff, 0x00008400    ; 00db0: s_mov_b32 s1, 0x8400
    dd 0xbe800081    ; 00db8: s_mov_b32 s0, 1
    dd 0xbeaa0080    ; 00dbc: s_mov_b32 s42, 0
    dd 0xb0291400    ; 00dc0: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 00dc4: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 00dc8: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 00dd0: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x0d000000    ; 00dd8: s_mov_b32 s37, 0xd000000
    dd 0xbea400ff, 0x07910000    ; 00de0: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 00de8: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 00df0: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 00df4: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 00df8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 00dfc: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 00e08: v_nop
    dd 0x8b007e17    ; 00e0c: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 00e10: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 00e14: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00000c00    ; 00e18: s_add_nc_u64 s[2:3], s[8:9], 0xc00
    dd 0xbe8100ff, 0x00018c00    ; 00e20: s_mov_b32 s1, 0x18c00
    dd 0x84269018    ; 00e28: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 00e2c: s_mov_b32 s42, 0
    dd 0xb0291400    ; 00e30: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 00e34: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 00e38: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x0e000000    ; 00e40: s_mov_b32 s37, 0xe000000
    dd 0xbea400ff, 0x07910000    ; 00e48: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 00e50: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 00e58: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 00e5c: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 00e60: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 00e64: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 00e70: v_nop
    dd 0x7f4e03a5    ; 00e74: v_mov_b32_e32 v167, v165
    dd 0x8b007e16    ; 00e78: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 00e7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 00e80: v_nop
    dd 0x7e000000    ; 00e84: v_nop
    dd 0x7e000000    ; 00e88: v_nop
    dd 0x7fd003a3    ; 00e8c: v_mov_b32_e32 v232, v163
    dd 0xbf880f9f    ; 00e90: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 00e94: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 00e9c: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 00ea4: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 00eac: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 00eb4: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 00ebc: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 00ec4: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 00ecc: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 00ed4: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 00edc: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 00ee4: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 00eec: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 00ef4: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 00efc: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 00f04: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 00f0c: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 00f14: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 00f1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 00f20: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 00f28: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 00f2c: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 00f34: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 00f3c: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 00f44: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 00f4c: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 00f50: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 00f58: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 00f60: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 00f68: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 00f70: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 00f74: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 00f7c: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 00f84: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 00f8c: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 00f94: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 00f98: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 00fa0: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 00fa8: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 00fb0: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 00fb8: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 00fbc: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 00fc4: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 00fcc: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 00fd4: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 00fdc: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 00fe0: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 00fe4: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 00fe8: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 00fec: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00ff0: s_barrier_signal -1
    dd 0x8b007e16    ; 00ff4: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 00ff8: s_barrier_wait 0xffff
    dd 0xbfa10018    ; 00ffc: s_cbranch_scc0 24
    dd 0xa982ff12, 0x00001000    ; 01000: s_add_nc_u64 s[2:3], s[18:19], 0x1000
    dd 0xbe8100ff, 0x00010800    ; 01008: s_mov_b32 s1, 0x10800
    dd 0xbe800081    ; 01010: s_mov_b32 s0, 1
    dd 0xbeaa0080    ; 01014: s_mov_b32 s42, 0
    dd 0xb0291400    ; 01018: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 0101c: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 01020: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 01028: s_mov_b32 s38, 0x400000
    dd 0xbea504b0    ; 01030: s_brev_b32 s37, 48
    dd 0xbea400ff, 0x07910000    ; 01034: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 0103c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 01044: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 01048: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 0104c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 01050: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 0105c: v_nop
    dd 0x8b007e17    ; 01060: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 01064: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 01068: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00000e00    ; 0106c: s_add_nc_u64 s[2:3], s[8:9], 0xe00
    dd 0xbe8100ff, 0x0002d600    ; 01074: s_mov_b32 s1, 0x2d600
    dd 0x84269018    ; 0107c: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 01080: s_mov_b32 s42, 0
    dd 0xb0291400    ; 01084: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 01088: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 0108c: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x0d000000    ; 01094: s_mov_b32 s37, 0xd000000
    dd 0xbea400ff, 0x07910000    ; 0109c: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 010a4: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 010ac: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 010b0: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 010b4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 010b8: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 010c4: v_nop
    dd 0x7f4e03a2    ; 010c8: v_mov_b32_e32 v167, v162
    dd 0x8b007e16    ; 010cc: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 010d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 010d4: v_nop
    dd 0x7e000000    ; 010d8: v_nop
    dd 0x7e000000    ; 010dc: v_nop
    dd 0x7fd00301    ; 010e0: v_mov_b32_e32 v232, v1
    dd 0xbf880f9f    ; 010e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 010e8: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 010f0: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 010f8: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 01100: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 01108: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 01110: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 01118: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 01120: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 01128: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 01130: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 01138: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 01140: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 01148: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 01150: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 01158: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 01160: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 01168: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 01170: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 01174: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 0117c: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 01180: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 01188: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 01190: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 01198: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 011a0: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 011a4: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 011ac: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 011b4: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 011bc: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 011c4: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 011c8: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 011d0: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 011d8: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 011e0: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 011e8: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 011ec: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 011f4: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 011fc: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 01204: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 0120c: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 01210: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 01218: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 01220: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 01228: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 01230: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 01234: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 01238: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 0123c: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 01240: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 01244: s_barrier_signal -1
    dd 0x8b007e16    ; 01248: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 0124c: s_barrier_wait 0xffff
    dd 0xbfa10018    ; 01250: s_cbranch_scc0 24
    dd 0xa982ff12, 0x00001200    ; 01254: s_add_nc_u64 s[2:3], s[18:19], 0x1200
    dd 0xbe810080    ; 0125c: s_mov_b32 s1, 0
    dd 0xbe800081    ; 01260: s_mov_b32 s0, 1
    dd 0xb0291400    ; 01264: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 01268: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 0126c: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 01274: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x0b000000    ; 0127c: s_mov_b32 s37, 0xb000000
    dd 0xbea400ff, 0x07910000    ; 01284: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 0128c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeaa0001    ; 01294: s_mov_b32 s42, s1
    dd 0xbe83129f    ; 01298: s_bitset1_b32 s3, 31
    dd 0xbeab0001    ; 0129c: s_mov_b32 s43, s1
    dd 0xbfcb000a    ; 012a0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 012a4: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 012b0: v_nop
    dd 0x8b007e17    ; 012b4: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 012b8: s_mov_b32 s0, 1
    dd 0xbfa10016    ; 012bc: s_cbranch_scc0 22
    dd 0xa982ff08, 0x00001000    ; 012c0: s_add_nc_u64 s[2:3], s[8:9], 0x1000
    dd 0xbe8100ff, 0x00018c00    ; 012c8: s_mov_b32 s1, 0x18c00
    dd 0x84269018    ; 012d0: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 012d4: s_mov_b32 s42, 0
    dd 0xb0291400    ; 012d8: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 012dc: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 012e0: s_mov_b32 s39, 0x1000000
    dd 0xbea504b0    ; 012e8: s_brev_b32 s37, 48
    dd 0xbea400ff, 0x07910000    ; 012ec: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 012f4: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 012fc: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 01300: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 01304: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 01308: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 01314: v_nop
    dd 0x7f4e03a4    ; 01318: v_mov_b32_e32 v167, v164
    dd 0x8b007e16    ; 0131c: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 01320: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 01324: v_nop
    dd 0x7e000000    ; 01328: v_nop
    dd 0x7e000000    ; 0132c: v_nop
    dd 0x7fd003a3    ; 01330: v_mov_b32_e32 v232, v163
    dd 0xbf880f9f    ; 01334: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 01338: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 01340: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 01348: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 01350: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 01358: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 01360: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 01368: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 01370: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 01378: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 01380: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 01388: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 01390: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 01398: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 013a0: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 013a8: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 013b0: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 013b8: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 013c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 013c4: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 013cc: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 013d0: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 013d8: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 013e0: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 013e8: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 013f0: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 013f4: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 013fc: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 01404: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 0140c: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 01414: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 01418: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 01420: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 01428: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 01430: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 01438: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 0143c: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 01444: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 0144c: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 01454: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 0145c: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 01460: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 01468: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 01470: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 01478: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 01480: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 01484: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 01488: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 0148c: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 01490: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 01494: s_barrier_signal -1
    dd 0x8b007e16    ; 01498: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 0149c: s_barrier_wait 0xffff
    dd 0xbfa10019    ; 014a0: s_cbranch_scc0 25
    dd 0xa982ff12, 0x00001400    ; 014a4: s_add_nc_u64 s[2:3], s[18:19], 0x1400
    dd 0xbe8100ff, 0x00008400    ; 014ac: s_mov_b32 s1, 0x8400
    dd 0xbe800081    ; 014b4: s_mov_b32 s0, 1
    dd 0xbeaa0080    ; 014b8: s_mov_b32 s42, 0
    dd 0xb0291400    ; 014bc: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 014c0: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 014c4: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 014cc: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x0a000000    ; 014d4: s_mov_b32 s37, 0xa000000
    dd 0xbea400ff, 0x07910000    ; 014dc: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 014e4: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 014ec: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 014f0: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 014f4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 014f8: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 01504: v_nop
    dd 0x8b007e17    ; 01508: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 0150c: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 01510: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00001200    ; 01514: s_add_nc_u64 s[2:3], s[8:9], 0x1200
    dd 0xbe8100ff, 0x0002d600    ; 0151c: s_mov_b32 s1, 0x2d600
    dd 0x84269018    ; 01524: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 01528: s_mov_b32 s42, 0
    dd 0xb0291400    ; 0152c: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 01530: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 01534: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x0b000000    ; 0153c: s_mov_b32 s37, 0xb000000
    dd 0xbea400ff, 0x07910000    ; 01544: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 0154c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 01554: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 01558: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 0155c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 01560: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 0156c: v_nop
    dd 0x7f4e03a5    ; 01570: v_mov_b32_e32 v167, v165
    dd 0x8b007e16    ; 01574: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 01578: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 0157c: v_nop
    dd 0x7e000000    ; 01580: v_nop
    dd 0x7e000000    ; 01584: v_nop
    dd 0x7fd00301    ; 01588: v_mov_b32_e32 v232, v1
    dd 0xbf880f9f    ; 0158c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 01590: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 01598: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 015a0: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 015a8: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 015b0: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 015b8: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 015c0: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 015c8: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 015d0: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 015d8: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 015e0: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 015e8: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 015f0: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 015f8: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 01600: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 01608: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 01610: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 01618: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 0161c: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 01624: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 01628: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 01630: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 01638: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 01640: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 01648: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 0164c: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 01654: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 0165c: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 01664: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 0166c: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 01670: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 01678: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 01680: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 01688: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 01690: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 01694: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 0169c: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 016a4: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 016ac: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 016b4: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 016b8: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 016c0: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 016c8: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 016d0: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 016d8: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 016dc: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 016e0: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 016e4: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 016e8: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 016ec: s_barrier_signal -1
    dd 0x8b007e16    ; 016f0: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 016f4: s_barrier_wait 0xffff
    dd 0xbfa10019    ; 016f8: s_cbranch_scc0 25
    dd 0xa982ff12, 0x00001600    ; 016fc: s_add_nc_u64 s[2:3], s[18:19], 0x1600
    dd 0xbe8100ff, 0x00010800    ; 01704: s_mov_b32 s1, 0x10800
    dd 0xbe800081    ; 0170c: s_mov_b32 s0, 1
    dd 0xbeaa0080    ; 01710: s_mov_b32 s42, 0
    dd 0xb0291400    ; 01714: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 01718: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 0171c: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 01724: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x09000000    ; 0172c: s_mov_b32 s37, 0x9000000
    dd 0xbea400ff, 0x07910000    ; 01734: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 0173c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 01744: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 01748: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 0174c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 01750: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 0175c: v_nop
    dd 0x8b007e17    ; 01760: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 01764: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 01768: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00001400    ; 0176c: s_add_nc_u64 s[2:3], s[8:9], 0x1400
    dd 0xbe8100ff, 0x00018c00    ; 01774: s_mov_b32 s1, 0x18c00
    dd 0x84269018    ; 0177c: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 01780: s_mov_b32 s42, 0
    dd 0xb0291400    ; 01784: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 01788: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 0178c: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x0a000000    ; 01794: s_mov_b32 s37, 0xa000000
    dd 0xbea400ff, 0x07910000    ; 0179c: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 017a4: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 017ac: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 017b0: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 017b4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 017b8: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 017c4: v_nop
    dd 0x7f4e03a2    ; 017c8: v_mov_b32_e32 v167, v162
    dd 0x8b007e16    ; 017cc: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 017d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 017d4: v_nop
    dd 0x7e000000    ; 017d8: v_nop
    dd 0x7e000000    ; 017dc: v_nop
    dd 0x7fd003a3    ; 017e0: v_mov_b32_e32 v232, v163
    dd 0xbf880f9f    ; 017e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 017e8: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 017f0: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 017f8: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 01800: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 01808: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 01810: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 01818: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 01820: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 01828: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 01830: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 01838: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 01840: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 01848: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 01850: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 01858: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 01860: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 01868: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 01870: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 01874: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 0187c: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 01880: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 01888: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 01890: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 01898: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 018a0: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 018a4: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 018ac: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 018b4: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 018bc: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 018c4: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 018c8: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 018d0: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 018d8: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 018e0: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 018e8: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 018ec: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 018f4: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 018fc: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 01904: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 0190c: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 01910: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 01918: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 01920: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 01928: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 01930: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 01934: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 01938: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 0193c: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 01940: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 01944: s_barrier_signal -1
    dd 0x8b007e16    ; 01948: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 0194c: s_barrier_wait 0xffff
    dd 0xbfa10017    ; 01950: s_cbranch_scc0 23
    dd 0xa982ff12, 0x00001800    ; 01954: s_add_nc_u64 s[2:3], s[18:19], 0x1800
    dd 0xbe810080    ; 0195c: s_mov_b32 s1, 0
    dd 0xbe800081    ; 01960: s_mov_b32 s0, 1
    dd 0xb0291400    ; 01964: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 01968: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 0196c: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 01974: s_mov_b32 s38, 0x400000
    dd 0xbea50490    ; 0197c: s_brev_b32 s37, 16
    dd 0xbea400ff, 0x07910000    ; 01980: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 01988: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeaa0001    ; 01990: s_mov_b32 s42, s1
    dd 0xbe83129f    ; 01994: s_bitset1_b32 s3, 31
    dd 0xbeab0001    ; 01998: s_mov_b32 s43, s1
    dd 0xbfcb000a    ; 0199c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 019a0: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 019ac: v_nop
    dd 0x8b007e17    ; 019b0: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 019b4: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 019b8: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00001600    ; 019bc: s_add_nc_u64 s[2:3], s[8:9], 0x1600
    dd 0xbe8100ff, 0x0002d600    ; 019c4: s_mov_b32 s1, 0x2d600
    dd 0x84269018    ; 019cc: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 019d0: s_mov_b32 s42, 0
    dd 0xb0291400    ; 019d4: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 019d8: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 019dc: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x09000000    ; 019e4: s_mov_b32 s37, 0x9000000
    dd 0xbea400ff, 0x07910000    ; 019ec: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 019f4: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 019fc: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 01a00: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 01a04: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 01a08: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 01a14: v_nop
    dd 0x7f4e03a4    ; 01a18: v_mov_b32_e32 v167, v164
    dd 0x8b007e16    ; 01a1c: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 01a20: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 01a24: v_nop
    dd 0x7e000000    ; 01a28: v_nop
    dd 0x7e000000    ; 01a2c: v_nop
    dd 0x7fd00301    ; 01a30: v_mov_b32_e32 v232, v1
    dd 0xbf880f9f    ; 01a34: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 01a38: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 01a40: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 01a48: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 01a50: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 01a58: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 01a60: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 01a68: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 01a70: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 01a78: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 01a80: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 01a88: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 01a90: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 01a98: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 01aa0: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 01aa8: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 01ab0: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 01ab8: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 01ac0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 01ac4: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 01acc: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 01ad0: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 01ad8: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 01ae0: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 01ae8: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 01af0: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 01af4: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 01afc: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 01b04: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 01b0c: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 01b14: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 01b18: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 01b20: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 01b28: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 01b30: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 01b38: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 01b3c: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 01b44: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 01b4c: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 01b54: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 01b5c: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 01b60: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 01b68: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 01b70: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 01b78: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 01b80: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 01b84: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 01b88: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 01b8c: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 01b90: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 01b94: s_barrier_signal -1
    dd 0x8b007e16    ; 01b98: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 01b9c: s_barrier_wait 0xffff
    dd 0xbfa10019    ; 01ba0: s_cbranch_scc0 25
    dd 0xa982ff12, 0x00001a00    ; 01ba4: s_add_nc_u64 s[2:3], s[18:19], 0x1a00
    dd 0xbe8100ff, 0x00008400    ; 01bac: s_mov_b32 s1, 0x8400
    dd 0xbe800081    ; 01bb4: s_mov_b32 s0, 1
    dd 0xbeaa0080    ; 01bb8: s_mov_b32 s42, 0
    dd 0xb0291400    ; 01bbc: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 01bc0: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 01bc4: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 01bcc: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x07000000    ; 01bd4: s_mov_b32 s37, 0x7000000
    dd 0xbea400ff, 0x07910000    ; 01bdc: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 01be4: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 01bec: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 01bf0: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 01bf4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 01bf8: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 01c04: v_nop
    dd 0x8b007e17    ; 01c08: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 01c0c: s_mov_b32 s0, 1
    dd 0xbfa10016    ; 01c10: s_cbranch_scc0 22
    dd 0xa982ff08, 0x00001800    ; 01c14: s_add_nc_u64 s[2:3], s[8:9], 0x1800
    dd 0xbe8100ff, 0x00018c00    ; 01c1c: s_mov_b32 s1, 0x18c00
    dd 0x84269018    ; 01c24: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 01c28: s_mov_b32 s42, 0
    dd 0xb0291400    ; 01c2c: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 01c30: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 01c34: s_mov_b32 s39, 0x1000000
    dd 0xbea50490    ; 01c3c: s_brev_b32 s37, 16
    dd 0xbea400ff, 0x07910000    ; 01c40: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 01c48: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 01c50: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 01c54: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 01c58: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 01c5c: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 01c68: v_nop
    dd 0x7f4e03a5    ; 01c6c: v_mov_b32_e32 v167, v165
    dd 0x8b007e16    ; 01c70: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 01c74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 01c78: v_nop
    dd 0x7e000000    ; 01c7c: v_nop
    dd 0x7e000000    ; 01c80: v_nop
    dd 0x7fd003a3    ; 01c84: v_mov_b32_e32 v232, v163
    dd 0xbf880f9f    ; 01c88: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 01c8c: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 01c94: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 01c9c: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 01ca4: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 01cac: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 01cb4: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 01cbc: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 01cc4: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 01ccc: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 01cd4: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 01cdc: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 01ce4: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 01cec: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 01cf4: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 01cfc: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 01d04: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 01d0c: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 01d14: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 01d18: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 01d20: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 01d24: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 01d2c: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 01d34: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 01d3c: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 01d44: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 01d48: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 01d50: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 01d58: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 01d60: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 01d68: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 01d6c: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 01d74: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 01d7c: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 01d84: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 01d8c: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 01d90: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 01d98: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 01da0: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 01da8: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 01db0: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 01db4: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 01dbc: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 01dc4: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 01dcc: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 01dd4: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 01dd8: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 01ddc: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 01de0: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 01de4: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 01de8: s_barrier_signal -1
    dd 0x8b007e16    ; 01dec: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 01df0: s_barrier_wait 0xffff
    dd 0xbfa10019    ; 01df4: s_cbranch_scc0 25
    dd 0xa982ff12, 0x00001c00    ; 01df8: s_add_nc_u64 s[2:3], s[18:19], 0x1c00
    dd 0xbe8100ff, 0x00010800    ; 01e00: s_mov_b32 s1, 0x10800
    dd 0xbe800081    ; 01e08: s_mov_b32 s0, 1
    dd 0xbeaa0080    ; 01e0c: s_mov_b32 s42, 0
    dd 0xb0291400    ; 01e10: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 01e14: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 01e18: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 01e20: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x06000000    ; 01e28: s_mov_b32 s37, 0x6000000
    dd 0xbea400ff, 0x07910000    ; 01e30: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 01e38: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 01e40: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 01e44: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 01e48: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 01e4c: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 01e58: v_nop
    dd 0x8b007e17    ; 01e5c: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 01e60: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 01e64: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00001a00    ; 01e68: s_add_nc_u64 s[2:3], s[8:9], 0x1a00
    dd 0xbe8100ff, 0x0002d600    ; 01e70: s_mov_b32 s1, 0x2d600
    dd 0x84269018    ; 01e78: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 01e7c: s_mov_b32 s42, 0
    dd 0xb0291400    ; 01e80: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 01e84: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 01e88: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x07000000    ; 01e90: s_mov_b32 s37, 0x7000000
    dd 0xbea400ff, 0x07910000    ; 01e98: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 01ea0: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 01ea8: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 01eac: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 01eb0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 01eb4: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 01ec0: v_nop
    dd 0x7f4e03a2    ; 01ec4: v_mov_b32_e32 v167, v162
    dd 0x8b007e16    ; 01ec8: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 01ecc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 01ed0: v_nop
    dd 0x7e000000    ; 01ed4: v_nop
    dd 0x7e000000    ; 01ed8: v_nop
    dd 0x7fd00301    ; 01edc: v_mov_b32_e32 v232, v1
    dd 0xbf880f9f    ; 01ee0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 01ee4: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 01eec: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 01ef4: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 01efc: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 01f04: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 01f0c: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 01f14: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 01f1c: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 01f24: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 01f2c: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 01f34: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 01f3c: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 01f44: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 01f4c: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 01f54: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 01f5c: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 01f64: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 01f6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 01f70: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 01f78: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 01f7c: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 01f84: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 01f8c: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 01f94: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 01f9c: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 01fa0: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 01fa8: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 01fb0: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 01fb8: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 01fc0: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 01fc4: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 01fcc: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 01fd4: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 01fdc: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 01fe4: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 01fe8: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 01ff0: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 01ff8: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 02000: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 02008: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 0200c: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 02014: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 0201c: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 02024: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 0202c: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 02030: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 02034: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 02038: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 0203c: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 02040: s_barrier_signal -1
    dd 0x8b007e16    ; 02044: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 02048: s_barrier_wait 0xffff
    dd 0xbfa10018    ; 0204c: s_cbranch_scc0 24
    dd 0xa982ff12, 0x00001e00    ; 02050: s_add_nc_u64 s[2:3], s[18:19], 0x1e00
    dd 0xbe810080    ; 02058: s_mov_b32 s1, 0
    dd 0xbe800081    ; 0205c: s_mov_b32 s0, 1
    dd 0xb0291400    ; 02060: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 02064: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 02068: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 02070: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x05000000    ; 02078: s_mov_b32 s37, 0x5000000
    dd 0xbea400ff, 0x07910000    ; 02080: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 02088: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeaa0001    ; 02090: s_mov_b32 s42, s1
    dd 0xbe83129f    ; 02094: s_bitset1_b32 s3, 31
    dd 0xbeab0001    ; 02098: s_mov_b32 s43, s1
    dd 0xbfcb000a    ; 0209c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 020a0: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 020ac: v_nop
    dd 0x8b007e17    ; 020b0: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 020b4: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 020b8: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00001c00    ; 020bc: s_add_nc_u64 s[2:3], s[8:9], 0x1c00
    dd 0xbe8100ff, 0x00018c00    ; 020c4: s_mov_b32 s1, 0x18c00
    dd 0x84269018    ; 020cc: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 020d0: s_mov_b32 s42, 0
    dd 0xb0291400    ; 020d4: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 020d8: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 020dc: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x06000000    ; 020e4: s_mov_b32 s37, 0x6000000
    dd 0xbea400ff, 0x07910000    ; 020ec: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 020f4: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 020fc: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 02100: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 02104: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 02108: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 02114: v_nop
    dd 0x7f4e03a4    ; 02118: v_mov_b32_e32 v167, v164
    dd 0x8b007e16    ; 0211c: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 02120: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 02124: v_nop
    dd 0x7e000000    ; 02128: v_nop
    dd 0x7e000000    ; 0212c: v_nop
    dd 0x7fd003a3    ; 02130: v_mov_b32_e32 v232, v163
    dd 0xbf880f9f    ; 02134: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 02138: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 02140: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 02148: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 02150: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 02158: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 02160: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 02168: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 02170: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 02178: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 02180: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 02188: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 02190: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 02198: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 021a0: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 021a8: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 021b0: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 021b8: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 021c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 021c4: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 021cc: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 021d0: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 021d8: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 021e0: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 021e8: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 021f0: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 021f4: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 021fc: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 02204: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 0220c: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 02214: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 02218: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 02220: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 02228: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 02230: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 02238: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 0223c: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 02244: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 0224c: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 02254: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 0225c: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 02260: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 02268: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 02270: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 02278: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 02280: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 02284: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 02288: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 0228c: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 02290: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 02294: s_barrier_signal -1
    dd 0x8b007e16    ; 02298: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 0229c: s_barrier_wait 0xffff
    dd 0xbfa10018    ; 022a0: s_cbranch_scc0 24
    dd 0xa982ff12, 0x00002000    ; 022a4: s_add_nc_u64 s[2:3], s[18:19], 0x2000
    dd 0xbe8100ff, 0x00008400    ; 022ac: s_mov_b32 s1, 0x8400
    dd 0xbe800081    ; 022b4: s_mov_b32 s0, 1
    dd 0xbeaa0080    ; 022b8: s_mov_b32 s42, 0
    dd 0xb0291400    ; 022bc: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 022c0: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 022c4: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 022cc: s_mov_b32 s38, 0x400000
    dd 0xbea504a0    ; 022d4: s_brev_b32 s37, 32
    dd 0xbea400ff, 0x07910000    ; 022d8: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 022e0: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 022e8: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 022ec: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 022f0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 022f4: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 02300: v_nop
    dd 0x8b007e17    ; 02304: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 02308: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 0230c: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00001e00    ; 02310: s_add_nc_u64 s[2:3], s[8:9], 0x1e00
    dd 0xbe8100ff, 0x0002d600    ; 02318: s_mov_b32 s1, 0x2d600
    dd 0x84269018    ; 02320: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 02324: s_mov_b32 s42, 0
    dd 0xb0291400    ; 02328: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 0232c: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 02330: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x05000000    ; 02338: s_mov_b32 s37, 0x5000000
    dd 0xbea400ff, 0x07910000    ; 02340: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 02348: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 02350: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 02354: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 02358: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 0235c: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 02368: v_nop
    dd 0x7f4e03a5    ; 0236c: v_mov_b32_e32 v167, v165
    dd 0x8b007e16    ; 02370: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 02374: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 02378: v_nop
    dd 0x7e000000    ; 0237c: v_nop
    dd 0x7e000000    ; 02380: v_nop
    dd 0x7fd00301    ; 02384: v_mov_b32_e32 v232, v1
    dd 0xbf880f9f    ; 02388: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 0238c: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 02394: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 0239c: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 023a4: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 023ac: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 023b4: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 023bc: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 023c4: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 023cc: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 023d4: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 023dc: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 023e4: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 023ec: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 023f4: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 023fc: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 02404: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 0240c: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 02414: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 02418: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 02420: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 02424: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 0242c: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 02434: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 0243c: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 02444: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 02448: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 02450: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 02458: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 02460: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 02468: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 0246c: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 02474: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 0247c: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 02484: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 0248c: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 02490: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 02498: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 024a0: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 024a8: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 024b0: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 024b4: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 024bc: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 024c4: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 024cc: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 024d4: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 024d8: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 024dc: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 024e0: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 024e4: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 024e8: s_barrier_signal -1
    dd 0x8b007e16    ; 024ec: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 024f0: s_barrier_wait 0xffff
    dd 0xbfa10019    ; 024f4: s_cbranch_scc0 25
    dd 0xa982ff12, 0x00002200    ; 024f8: s_add_nc_u64 s[2:3], s[18:19], 0x2200
    dd 0xbe8100ff, 0x00010800    ; 02500: s_mov_b32 s1, 0x10800
    dd 0xbe800081    ; 02508: s_mov_b32 s0, 1
    dd 0xbeaa0080    ; 0250c: s_mov_b32 s42, 0
    dd 0xb0291400    ; 02510: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 02514: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 02518: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 02520: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x03000000    ; 02528: s_mov_b32 s37, 0x3000000
    dd 0xbea400ff, 0x07910000    ; 02530: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 02538: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 02540: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 02544: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 02548: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 0254c: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 02558: v_nop
    dd 0x8b007e17    ; 0255c: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 02560: s_mov_b32 s0, 1
    dd 0xbfa10016    ; 02564: s_cbranch_scc0 22
    dd 0xa982ff08, 0x00002000    ; 02568: s_add_nc_u64 s[2:3], s[8:9], 0x2000
    dd 0xbe8100ff, 0x00018c00    ; 02570: s_mov_b32 s1, 0x18c00
    dd 0x84269018    ; 02578: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 0257c: s_mov_b32 s42, 0
    dd 0xb0291400    ; 02580: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 02584: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 02588: s_mov_b32 s39, 0x1000000
    dd 0xbea504a0    ; 02590: s_brev_b32 s37, 32
    dd 0xbea400ff, 0x07910000    ; 02594: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 0259c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 025a4: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 025a8: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 025ac: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 025b0: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 025bc: v_nop
    dd 0x7f4e03a2    ; 025c0: v_mov_b32_e32 v167, v162
    dd 0x8b007e16    ; 025c4: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 025c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 025cc: v_nop
    dd 0x7e000000    ; 025d0: v_nop
    dd 0x7e000000    ; 025d4: v_nop
    dd 0x7fd003a3    ; 025d8: v_mov_b32_e32 v232, v163
    dd 0xbf880f9f    ; 025dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 025e0: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 025e8: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 025f0: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 025f8: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 02600: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 02608: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 02610: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 02618: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 02620: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 02628: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 02630: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 02638: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 02640: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 02648: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 02650: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 02658: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 02660: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 02668: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 0266c: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 02674: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 02678: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 02680: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 02688: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 02690: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 02698: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 0269c: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 026a4: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 026ac: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 026b4: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 026bc: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 026c0: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 026c8: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 026d0: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 026d8: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 026e0: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 026e4: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 026ec: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 026f4: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 026fc: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 02704: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 02708: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 02710: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 02718: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 02720: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 02728: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 0272c: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 02730: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 02734: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 02738: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 0273c: s_barrier_signal -1
    dd 0x8b007e16    ; 02740: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 02744: s_barrier_wait 0xffff
    dd 0xbfa10017    ; 02748: s_cbranch_scc0 23
    dd 0xa982ff12, 0x00002400    ; 0274c: s_add_nc_u64 s[2:3], s[18:19], 0x2400
    dd 0xbe810080    ; 02754: s_mov_b32 s1, 0
    dd 0xbe800081    ; 02758: s_mov_b32 s0, 1
    dd 0xb0291400    ; 0275c: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 02760: s_mov_b32 s40, 64
    dd 0xbea700ff, 0x01000000    ; 02764: s_mov_b32 s39, 0x1000000
    dd 0xbea600ff, 0x00400000    ; 0276c: s_mov_b32 s38, 0x400000
    dd 0xbea504c0    ; 02774: s_brev_b32 s37, 64
    dd 0xbea400ff, 0x07910000    ; 02778: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 02780: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeaa0001    ; 02788: s_mov_b32 s42, s1
    dd 0xbe83129f    ; 0278c: s_bitset1_b32 s3, 31
    dd 0xbeab0001    ; 02790: s_mov_b32 s43, s1
    dd 0xbfcb000a    ; 02794: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 02798: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 027a4: v_nop
    dd 0x8b007e17    ; 027a8: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 027ac: s_mov_b32 s0, 1
    dd 0xbfa10017    ; 027b0: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00002200    ; 027b4: s_add_nc_u64 s[2:3], s[8:9], 0x2200
    dd 0xbe8100ff, 0x0002d600    ; 027bc: s_mov_b32 s1, 0x2d600
    dd 0x84269018    ; 027c4: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 027c8: s_mov_b32 s42, 0
    dd 0xb0291400    ; 027cc: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 027d0: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 027d4: s_mov_b32 s39, 0x1000000
    dd 0xbea500ff, 0x03000000    ; 027dc: s_mov_b32 s37, 0x3000000
    dd 0xbea400ff, 0x07910000    ; 027e4: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 027ec: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 027f4: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 027f8: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 027fc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 02800: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 0280c: v_nop
    dd 0x7f4e03a4    ; 02810: v_mov_b32_e32 v167, v164
    dd 0x8b007e16    ; 02814: s_and_b32 s0, s22, exec_lo
    dd 0xbf88ff83    ; 02818: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 0281c: v_nop
    dd 0x7e000000    ; 02820: v_nop
    dd 0x7e000000    ; 02824: v_nop
    dd 0x7fd00301    ; 02828: v_mov_b32_e32 v232, v1
    dd 0xbf880f9f    ; 0282c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a7    ; 02830: ds_load_b128 v[172:175], v167 offset:16
    dd 0xdbfc0000, 0xa80000a7    ; 02838: ds_load_b128 v[168:171], v167
    dd 0xdbfc2110, 0xb40000a7    ; 02840: ds_load_b128 v[180:183], v167 offset:8464
    dd 0xdbfc2100, 0xb00000a7    ; 02848: ds_load_b128 v[176:179], v167 offset:8448
    dd 0xdbfc4210, 0xbc0000a7    ; 02850: ds_load_b128 v[188:191], v167 offset:16912
    dd 0xdbfc4200, 0xb80000a7    ; 02858: ds_load_b128 v[184:187], v167 offset:16896
    dd 0xdbfc6310, 0xc40000a7    ; 02860: ds_load_b128 v[196:199], v167 offset:25360
    dd 0xdbfc6300, 0xc00000a7    ; 02868: ds_load_b128 v[192:195], v167 offset:25344
    dd 0xdbfc0010, 0xcc0000e8    ; 02870: ds_load_b128 v[204:207], v232 offset:16
    dd 0xdbfc0000, 0xc80000e8    ; 02878: ds_load_b128 v[200:203], v232
    dd 0xdbfc2110, 0xd40000e8    ; 02880: ds_load_b128 v[212:215], v232 offset:8464
    dd 0xdbfc2100, 0xd00000e8    ; 02888: ds_load_b128 v[208:211], v232 offset:8448
    dd 0xdbfc4210, 0xdc0000e8    ; 02890: ds_load_b128 v[220:223], v232 offset:16912
    dd 0xdbfc4200, 0xd80000e8    ; 02898: ds_load_b128 v[216:219], v232 offset:16896
    dd 0xdbfc6310, 0xe40000e8    ; 028a0: ds_load_b128 v[228:231], v232 offset:25360
    dd 0xdbfc6300, 0xe00000e8    ; 028a8: ds_load_b128 v[224:227], v232 offset:25344
    dd 0xdbfc8410, 0xec0000e8    ; 028b0: ds_load_b128 v[236:239], v232 offset:33808
    dd 0xbf88ff83    ; 028b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc8400, 0xe80000e8    ; 028bc: ds_load_b128 v[232:235], v232 offset:33792
    dd 0xbfc60008    ; 028c4: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 028c8: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 028d0: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 028d8: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 028e0: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 028e8: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 028ec: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 028f4: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 028fc: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 02904: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 0290c: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 02910: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 02918: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 02920: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 02928: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 02930: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 02934: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 0293c: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 02944: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 0294c: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 02954: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 02958: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 02960: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 02968: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 02970: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 02978: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 0297c: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 02980: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 02984: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 02988: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 0298c: s_barrier_signal -1
    dd 0x8b007e16    ; 02990: s_and_b32 s0, s22, exec_lo
    dd 0xbf94ffff    ; 02994: s_barrier_wait 0xffff
    dd 0xbfa10018    ; 02998: s_cbranch_scc0 24
    dd 0xa982ff12, 0x00002600    ; 0299c: s_add_nc_u64 s[2:3], s[18:19], 0x2600
    dd 0xbe8100ff, 0x00008400    ; 029a4: s_mov_b32 s1, 0x8400
    dd 0xbe800081    ; 029ac: s_mov_b32 s0, 1
    dd 0xbeaa0080    ; 029b0: s_mov_b32 s42, 0
    dd 0xb0291400    ; 029b4: s_movk_i32 s41, 0x1400
    dd 0xbea800c0    ; 029b8: s_mov_b32 s40, 64
    dd 0xbea600ff, 0x00400000    ; 029bc: s_mov_b32 s38, 0x400000
    dd 0xbea500ff, 0x01000000    ; 029c4: s_mov_b32 s37, 0x1000000
    dd 0xbea400ff, 0x07910000    ; 029cc: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 029d4: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbea70025    ; 029dc: s_mov_b32 s39, s37
    dd 0xbe83129f    ; 029e0: s_bitset1_b32 s3, 31
    dd 0xbeab002a    ; 029e4: s_mov_b32 s43, s42
    dd 0xbfcb000a    ; 029e8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2400    ; 029ec: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 029f8: v_nop
    dd 0x8b007e17    ; 029fc: s_and_b32 s0, s23, exec_lo
    dd 0xbe800081    ; 02a00: s_mov_b32 s0, 1
    dd 0xbfa10016    ; 02a04: s_cbranch_scc0 22
    dd 0xa982ff08, 0x00002400    ; 02a08: s_add_nc_u64 s[2:3], s[8:9], 0x2400
    dd 0xbe8100ff, 0x00018c00    ; 02a10: s_mov_b32 s1, 0x18c00
    dd 0x84269018    ; 02a18: s_lshl_b32 s38, s24, 16
    dd 0xbeaa0080    ; 02a1c: s_mov_b32 s42, 0
    dd 0xb0291400    ; 02a20: s_movk_i32 s41, 0x1400
    dd 0xb02800a0    ; 02a24: s_movk_i32 s40, 0xa0
    dd 0xbea700ff, 0x01000000    ; 02a28: s_mov_b32 s39, 0x1000000
    dd 0xbea504c0    ; 02a30: s_brev_b32 s37, 64
    dd 0xbea400ff, 0x07910000    ; 02a34: s_mov_b32 s36, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 02a3c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeab002a    ; 02a44: s_mov_b32 s43, s42
    dd 0xbe83129f    ; 02a48: s_bitset1_b32 s3, 31
    dd 0xbfcb000a    ; 02a4c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 02a50: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 02a5c: v_nop
    dd 0x8b007e16    ; 02a60: s_and_b32 s0, s22, exec_lo
    dd 0xbf883f9f    ; 02a64: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc0010, 0xac0000a5    ; 02a68: ds_load_b128 v[172:175], v165 offset:16
    dd 0xdbfc0000, 0xa80000a5    ; 02a70: ds_load_b128 v[168:171], v165
    dd 0xbf882f9f    ; 02a78: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc2110, 0xb40000a5    ; 02a7c: ds_load_b128 v[180:183], v165 offset:8464
    dd 0xdbfc2100, 0xb00000a5    ; 02a84: ds_load_b128 v[176:179], v165 offset:8448
    dd 0xbf881f9f    ; 02a8c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc4210, 0xbc0000a5    ; 02a90: ds_load_b128 v[188:191], v165 offset:16912
    dd 0xdbfc4200, 0xb80000a5    ; 02a98: ds_load_b128 v[184:187], v165 offset:16896
    dd 0xbf880f9f    ; 02aa0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6310, 0xc40000a5    ; 02aa4: ds_load_b128 v[196:199], v165 offset:25360
    dd 0xdbfc6300, 0xc00000a5    ; 02aac: ds_load_b128 v[192:195], v165 offset:25344
    dd 0xbf88ff83    ; 02ab4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7f4a03a3    ; 02ab8: v_mov_b32_e32 v165, v163
    dd 0xbf880f9f    ; 02abc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xcc0000a5    ; 02ac0: ds_load_b128 v[204:207], v165 offset:16
    dd 0xdbfc0000, 0xc80000a5    ; 02ac8: ds_load_b128 v[200:203], v165
    dd 0xdbfc2110, 0xd40000a5    ; 02ad0: ds_load_b128 v[212:215], v165 offset:8464
    dd 0xdbfc2100, 0xd00000a5    ; 02ad8: ds_load_b128 v[208:211], v165 offset:8448
    dd 0xdbfc4210, 0xdc0000a5    ; 02ae0: ds_load_b128 v[220:223], v165 offset:16912
    dd 0xdbfc4200, 0xd80000a5    ; 02ae8: ds_load_b128 v[216:219], v165 offset:16896
    dd 0xdbfc6310, 0xe40000a5    ; 02af0: ds_load_b128 v[228:231], v165 offset:25360
    dd 0xdbfc6300, 0xe00000a5    ; 02af8: ds_load_b128 v[224:227], v165 offset:25344
    dd 0xdbfc8410, 0xec0000a5    ; 02b00: ds_load_b128 v[236:239], v165 offset:33808
    dd 0xdbfc8400, 0xe80000a5    ; 02b08: ds_load_b128 v[232:235], v165 offset:33792
    dd 0xbfc60008    ; 02b10: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 02b14: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 02b1c: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 02b24: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 02b2c: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 02b34: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 02b38: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 02b40: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 02b48: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 02b50: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 02b58: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 02b5c: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 02b64: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 02b6c: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 02b74: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 02b7c: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 02b80: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 02b88: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 02b90: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 02b98: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 02ba0: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 02ba4: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 02bac: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 02bb4: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 02bbc: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 02bc4: s_cbranch_scc0 1
    dd 0xbfcb0001    ; 02bc8: s_wait_tensorcnt 0x1
    dd 0x8b007e17    ; 02bcc: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 02bd0: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 02bd4: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 02bd8: s_barrier_signal -1
    dd 0x8b007e17    ; 02bdc: s_and_b32 s0, s23, exec_lo
    dd 0xbf94ffff    ; 02be0: s_barrier_wait 0xffff
    dd 0xbfa10017    ; 02be4: s_cbranch_scc0 23
    dd 0xa982ff08, 0x00002600    ; 02be8: s_add_nc_u64 s[2:3], s[8:9], 0x2600
    dd 0xbe8100ff, 0x0002d600    ; 02bf0: s_mov_b32 s1, 0x2d600
    dd 0xbe800081    ; 02bf8: s_mov_b32 s0, 1
    dd 0x841a9018    ; 02bfc: s_lshl_b32 s26, s24, 16
    dd 0xbe9e0080    ; 02c00: s_mov_b32 s30, 0
    dd 0xb01d1400    ; 02c04: s_movk_i32 s29, 0x1400
    dd 0xb01c00a0    ; 02c08: s_movk_i32 s28, 0xa0
    dd 0xbe9900ff, 0x01000000    ; 02c0c: s_mov_b32 s25, 0x1000000
    dd 0xbe9800ff, 0x07910000    ; 02c14: s_mov_b32 s24, 0x7910000
    dd 0x8b03ff03, 0x01ffffff    ; 02c1c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbe9b0019    ; 02c24: s_mov_b32 s27, s25
    dd 0xbe83129f    ; 02c28: s_bitset1_b32 s3, 31
    dd 0xbe9f001e    ; 02c2c: s_mov_b32 s31, s30
    dd 0xbfcb000a    ; 02c30: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1800    ; 02c34: tensor_load_to_lds s[0:3], s[24:31]
    dd 0x7e000000    ; 02c40: v_nop
    dd 0x8b007e16    ; 02c44: s_and_b32 s0, s22, exec_lo
    dd 0xbf883f9f    ; 02c48: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc0010, 0xac0000a2    ; 02c4c: ds_load_b128 v[172:175], v162 offset:16
    dd 0xdbfc0000, 0xa80000a2    ; 02c54: ds_load_b128 v[168:171], v162
    dd 0xbf882f9f    ; 02c5c: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc2110, 0xb40000a2    ; 02c60: ds_load_b128 v[180:183], v162 offset:8464
    dd 0xdbfc2100, 0xb00000a2    ; 02c68: ds_load_b128 v[176:179], v162 offset:8448
    dd 0xbf881f9f    ; 02c70: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc4210, 0xbc0000a2    ; 02c74: ds_load_b128 v[188:191], v162 offset:16912
    dd 0xdbfc4200, 0xb80000a2    ; 02c7c: ds_load_b128 v[184:187], v162 offset:16896
    dd 0xbf880f9f    ; 02c84: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6310, 0xc40000a2    ; 02c88: ds_load_b128 v[196:199], v162 offset:25360
    dd 0xdbfc6300, 0xc00000a2    ; 02c90: ds_load_b128 v[192:195], v162 offset:25344
    dd 0xdbfc0010, 0xcc000001    ; 02c98: ds_load_b128 v[204:207], v1 offset:16
    dd 0xdbfc0000, 0xc8000001    ; 02ca0: ds_load_b128 v[200:203], v1
    dd 0xdbfc2110, 0xd4000001    ; 02ca8: ds_load_b128 v[212:215], v1 offset:8464
    dd 0xdbfc2100, 0xd0000001    ; 02cb0: ds_load_b128 v[208:211], v1 offset:8448
    dd 0xdbfc4210, 0xdc000001    ; 02cb8: ds_load_b128 v[220:223], v1 offset:16912
    dd 0xdbfc4200, 0xd8000001    ; 02cc0: ds_load_b128 v[216:219], v1 offset:16896
    dd 0xdbfc6310, 0xe4000001    ; 02cc8: ds_load_b128 v[228:231], v1 offset:25360
    dd 0xdbfc6300, 0xe0000001    ; 02cd0: ds_load_b128 v[224:227], v1 offset:25344
    dd 0xdbfc8410, 0xec000001    ; 02cd8: ds_load_b128 v[236:239], v1 offset:33808
    dd 0xdbfc8400, 0xe8000001    ; 02ce0: ds_load_b128 v[232:235], v1 offset:33792
    dd 0xbfc60008    ; 02ce8: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 02cec: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b61c8    ; 02cf4: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[176:183], v[154:161]
    dd 0xcc620092, 0x1e4b71c8    ; 02cfc: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[184:191], v[146:153]
    dd 0xcc62008a, 0x1e2b81c8    ; 02d04: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[192:199], v[138:145]
    dd 0xbfc60006    ; 02d0c: s_wait_dscnt 0x6
    dd 0xcc62007a, 0x1deb51d0    ; 02d10: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xcc620072, 0x1dcb61d0    ; 02d18: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[176:183], v[114:121]
    dd 0xcc62006a, 0x1dab71d0    ; 02d20: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[184:191], v[106:113]
    dd 0xcc620062, 0x1d8b81d0    ; 02d28: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[192:199], v[98:105]
    dd 0xbfc60004    ; 02d30: s_wait_dscnt 0x4
    dd 0xcc62005a, 0x1d6b51d8    ; 02d34: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xcc620052, 0x1d4b61d8    ; 02d3c: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[176:183], v[82:89]
    dd 0xcc62004a, 0x1d2b71d8    ; 02d44: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[184:191], v[74:81]
    dd 0xcc620042, 0x1d0b81d8    ; 02d4c: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[192:199], v[66:73]
    dd 0xbfc60002    ; 02d54: s_wait_dscnt 0x2
    dd 0xcc62003a, 0x1ceb51e0    ; 02d58: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb61e0    ; 02d60: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[176:183], v[50:57]
    dd 0xcc62002a, 0x1cab71e0    ; 02d68: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[184:191], v[42:49]
    dd 0xcc620022, 0x1c8b81e0    ; 02d70: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[192:199], v[34:41]
    dd 0xbfc60000    ; 02d78: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6b51e8    ; 02d7c: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b61e8    ; 02d84: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[176:183], v[18:25]
    dd 0xcc62000a, 0x1c2b71e8    ; 02d8c: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[184:191], v[10:17]
    dd 0xcc620002, 0x1c0b81e8    ; 02d94: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[192:199], v[2:9]
    dd 0xbfa10001    ; 02d9c: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 02da0: s_wait_tensorcnt 0x0
    dd 0x8b007e17    ; 02da4: s_and_b32 s0, s23, exec_lo
    dd 0xbfa10001    ; 02da8: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 02dac: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 02db0: s_barrier_signal -1
    dd 0xbf88ff83    ; 02db4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552081, 0x0000009f, 0x014000a2    ; 02db8: v_dual_lshrrev_b32 v162, 1, v0 :: v_dual_bitop2_b32 v1, 31, v0 bitop3:0x40
    dd 0xd6560000, 0x06990c15    ; 02dc4: v_lshl_or_b32 v0, s21, 6, v166
    dd 0x9600ff05, 0x00000050    ; 02dcc: s_mul_i32 s0, s5, 0x50
    dd 0x84018f05    ; 02dd4: s_lshl_b32 s1, s5, 15
    dd 0xbf870002    ; 02dd8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf452082, 0x00010088, 0xa240a201    ; 02ddc: v_dual_lshlrev_b32 v1, 2, v1 :: v_dual_bitop2_b32 v162, 8, v162 bitop3:0x40
    dd 0x84028c04    ; 02de8: s_lshl_b32 s2, s4, 12
    dd 0x9603ff04, 0xfffff080    ; 02dec: s_mul_i32 s3, s4, 0xfffff080
    dd 0x81000a00    ; 02df4: s_add_co_i32 s0, s0, s10
    dd 0x8c010201    ; 02df8: s_or_b32 s1, s1, s2
    dd 0xd65800a5, 0x00134400    ; 02dfc: v_or3_b32 v165, s0, v162, s4
    dd 0x39440201    ; 02e04: v_or_b32_e32 v162, s1, v1
    dd 0x81010301    ; 02e08: s_add_co_i32 s1, s1, s3
    dd 0xbf94ffff    ; 02e0c: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 02e10: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0xac0000a4    ; 02e14: ds_load_b128 v[172:175], v164 offset:16
    dd 0xdbfc0000, 0xa80000a4    ; 02e1c: ds_load_b128 v[168:171], v164
    dd 0xdbfc6300, 0xb00000a4    ; 02e24: ds_load_b128 v[176:179], v164 offset:25344
    dd 0xdbfc2110, 0xbc0000a4    ; 02e2c: ds_load_b128 v[188:191], v164 offset:8464
    dd 0xdbfc2100, 0xb80000a4    ; 02e34: ds_load_b128 v[184:187], v164 offset:8448
    dd 0xdbfc4210, 0xc40000a4    ; 02e3c: ds_load_b128 v[196:199], v164 offset:16912
    dd 0xdbfc4200, 0xc00000a4    ; 02e44: ds_load_b128 v[192:195], v164 offset:16896
    dd 0xdbfc6310, 0xb40000a4    ; 02e4c: ds_load_b128 v[180:183], v164 offset:25360
    dd 0xbe8000ff, 0x00000400    ; 02e54: s_mov_b32 s0, 0x400
    dd 0xbf870009    ; 02e5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf412000, 0x00a20001, 0x015401a7    ; 02e60: v_dual_add_nc_u32 v167, s0, v162 :: v_dual_bitop2_b32 v1, s1, v1 bitop3:0x54
    dd 0x4b4d44ff, 0x00000800    ; 02e6c: v_add_nc_u32_e32 v166, 0x800, v162
    dd 0xbf88ff83    ; 02e74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4b4944ff, 0x00000c00    ; 02e78: v_add_nc_u32_e32 v164, 0xc00, v162
    dd 0x7c994a14    ; 02e80: v_cmp_gt_u32_e32 vcc_lo, s20, v165
    dd 0xdbfc0010, 0xcc0000a3    ; 02e84: ds_load_b128 v[204:207], v163 offset:16
    dd 0xdbfc0000, 0xc80000a3    ; 02e8c: ds_load_b128 v[200:203], v163
    dd 0xdbfc2110, 0xd40000a3    ; 02e94: ds_load_b128 v[212:215], v163 offset:8464
    dd 0xdbfc2100, 0xd00000a3    ; 02e9c: ds_load_b128 v[208:211], v163 offset:8448
    dd 0xdbfc4210, 0xdc0000a3    ; 02ea4: ds_load_b128 v[220:223], v163 offset:16912
    dd 0xdbfc4200, 0xd80000a3    ; 02eac: ds_load_b128 v[216:219], v163 offset:16896
    dd 0xdbfc6310, 0xe40000a3    ; 02eb4: ds_load_b128 v[228:231], v163 offset:25360
    dd 0xdbfc6300, 0xe00000a3    ; 02ebc: ds_load_b128 v[224:227], v163 offset:25344
    dd 0xdbfc8410, 0xec0000a3    ; 02ec4: ds_load_b128 v[236:239], v163 offset:33808
    dd 0xdbfc8400, 0xe80000a3    ; 02ecc: ds_load_b128 v[232:235], v163 offset:33792
    dd 0xbfc60008    ; 02ed4: s_wait_dscnt 0x8
    dd 0xcc620082, 0x1e0b51c8    ; 02ed8: v_wmma_f32_16x16x32_bf16 v[130:137], v[200:207], v[168:175], v[130:137]
    dd 0xcc62009a, 0x1e6b71c8    ; 02ee0: v_wmma_f32_16x16x32_bf16 v[154:161], v[200:207], v[184:191], v[154:161]
    dd 0xbfc60000    ; 02ee8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02eec: s_barrier_signal -1
    dd 0xcc620092, 0x1e4b81c8    ; 02ef0: v_wmma_f32_16x16x32_bf16 v[146:153], v[200:207], v[192:199], v[146:153]
    dd 0xcc62008a, 0x1e2b61c8    ; 02ef8: v_wmma_f32_16x16x32_bf16 v[138:145], v[200:207], v[176:183], v[138:145]
    dd 0xbf94ffff    ; 02f00: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 02f04: s_wait_alu depctr_va_vdst(0)
    dd 0xd838e0c0, 0x009998a6    ; 02f08: ds_store_2addr_b32 v166, v152, v153 offset0:192 offset1:224
    dd 0xd8382000, 0x008382a2    ; 02f10: ds_store_2addr_b32 v162, v130, v131 offset1:32
    dd 0xd8386040, 0x008584a2    ; 02f18: ds_store_2addr_b32 v162, v132, v133 offset0:64 offset1:96
    dd 0xd838a080, 0x008786a2    ; 02f20: ds_store_2addr_b32 v162, v134, v135 offset0:128 offset1:160
    dd 0xcc62007a, 0x1deb51d0    ; 02f28: v_wmma_f32_16x16x32_bf16 v[122:129], v[208:215], v[168:175], v[122:129]
    dd 0xd838e0c0, 0x009190a4    ; 02f30: ds_store_2addr_b32 v164, v144, v145 offset0:192 offset1:224
    dd 0xd8382000, 0x009b9aa7    ; 02f38: ds_store_2addr_b32 v167, v154, v155 offset1:32
    dd 0xd8386040, 0x009d9ca7    ; 02f40: ds_store_2addr_b32 v167, v156, v157 offset0:64 offset1:96
    dd 0xd838a080, 0x009f9ea7    ; 02f48: ds_store_2addr_b32 v167, v158, v159 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00a1a0a7    ; 02f50: ds_store_2addr_b32 v167, v160, v161 offset0:192 offset1:224
    dd 0xd8382000, 0x009392a6    ; 02f58: ds_store_2addr_b32 v166, v146, v147 offset1:32
    dd 0xd8386040, 0x009594a6    ; 02f60: ds_store_2addr_b32 v166, v148, v149 offset0:64 offset1:96
    dd 0xcc620072, 0x1dcb71d0    ; 02f68: v_wmma_f32_16x16x32_bf16 v[114:121], v[208:215], v[184:191], v[114:121]
    dd 0xd838a080, 0x009796a6    ; 02f70: ds_store_2addr_b32 v166, v150, v151 offset0:128 offset1:160
    dd 0xd838e0c0, 0x008988a2    ; 02f78: ds_store_2addr_b32 v162, v136, v137 offset0:192 offset1:224
    dd 0xd8382000, 0x008b8aa4    ; 02f80: ds_store_2addr_b32 v164, v138, v139 offset1:32
    dd 0xd8386040, 0x008d8ca4    ; 02f88: ds_store_2addr_b32 v164, v140, v141 offset0:64 offset1:96
    dd 0xd838a080, 0x008f8ea4    ; 02f90: ds_store_2addr_b32 v164, v142, v143 offset0:128 offset1:160
    dd 0xcc62006a, 0x1dab81d0    ; 02f98: v_wmma_f32_16x16x32_bf16 v[106:113], v[208:215], v[192:199], v[106:113]
    dd 0xcc620062, 0x1d8b61d0    ; 02fa0: v_wmma_f32_16x16x32_bf16 v[98:105], v[208:215], v[176:183], v[98:105]
    dd 0xcc62005a, 0x1d6b51d8    ; 02fa8: v_wmma_f32_16x16x32_bf16 v[90:97], v[216:223], v[168:175], v[90:97]
    dd 0xbfc60000    ; 02fb0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02fb4: s_barrier_signal -1
    dd 0xcc620052, 0x1d4b71d8    ; 02fb8: v_wmma_f32_16x16x32_bf16 v[82:89], v[216:223], v[184:191], v[82:89]
    dd 0xcc62004a, 0x1d2b81d8    ; 02fc0: v_wmma_f32_16x16x32_bf16 v[74:81], v[216:223], v[192:199], v[74:81]
    dd 0xbf94ffff    ; 02fc8: s_barrier_wait 0xffff
    dd 0xcc620042, 0x1d0b61d8    ; 02fcc: v_wmma_f32_16x16x32_bf16 v[66:73], v[216:223], v[176:183], v[66:73]
    dd 0xcc62003a, 0x1ceb51e0    ; 02fd4: v_wmma_f32_16x16x32_bf16 v[58:65], v[224:231], v[168:175], v[58:65]
    dd 0xcc620032, 0x1ccb71e0    ; 02fdc: v_wmma_f32_16x16x32_bf16 v[50:57], v[224:231], v[184:191], v[50:57]
    dd 0xcc62002a, 0x1cab81e0    ; 02fe4: v_wmma_f32_16x16x32_bf16 v[42:49], v[224:231], v[192:199], v[42:49]
    dd 0xcc620022, 0x1c8b61e0    ; 02fec: v_wmma_f32_16x16x32_bf16 v[34:41], v[224:231], v[176:183], v[34:41]
    dd 0xcc62001a, 0x1c6b51e8    ; 02ff4: v_wmma_f32_16x16x32_bf16 v[26:33], v[232:239], v[168:175], v[26:33]
    dd 0xcc620012, 0x1c4b71e8    ; 02ffc: v_wmma_f32_16x16x32_bf16 v[18:25], v[232:239], v[184:191], v[18:25]
    dd 0xcc62000a, 0x1c2b81e8    ; 03004: v_wmma_f32_16x16x32_bf16 v[10:17], v[232:239], v[192:199], v[10:17]
    dd 0xcc620002, 0x1c0b61e8    ; 0300c: v_wmma_f32_16x16x32_bf16 v[2:9], v[232:239], v[176:183], v[2:9]
    dd 0xbe80206a    ; 03014: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5006f    ; 03018: s_cbranch_execz 111
    dd 0xbf88ff9b    ; 0301c: s_wait_alu depctr_vm_vsrc(6)
    dd 0xd6350082, 0x0401ffa5, 0x00007e40    ; 03020: v_mad_u32 v130, v165, 0x7e40, v0
    dd 0x7f060280    ; 0302c: v_mov_b32_e32 v131, 0
    dd 0xd8e00400, 0x84000001    ; 03030: ds_load_2addr_stride64_b32 v[132:133], v1 offset1:4
    dd 0xd8e01410, 0x86000001    ; 03038: ds_load_2addr_stride64_b32 v[134:135], v1 offset0:16 offset1:20
    dd 0xbf88ff97    ; 03040: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd8e02420, 0x88000001    ; 03044: ds_load_2addr_stride64_b32 v[136:137], v1 offset0:32 offset1:36
    dd 0xbf88ff97    ; 0304c: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd8e03430, 0x8a000001    ; 03050: ds_load_2addr_stride64_b32 v[138:139], v1 offset0:48 offset1:52
    dd 0xbf88ff97    ; 03058: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd8e04440, 0x8c000001    ; 0305c: ds_load_2addr_stride64_b32 v[140:141], v1 offset0:64 offset1:68
    dd 0xbf88ff97    ; 03064: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd8e05450, 0x8e000001    ; 03068: ds_load_2addr_stride64_b32 v[142:143], v1 offset0:80 offset1:84
    dd 0xd6520082, 0x00410582    ; 03070: v_lshl_add_u64 v[130:131], v[130:131], 2, s[16:17]
    dd 0xd8e06460, 0x90000001    ; 03078: ds_load_2addr_stride64_b32 v[144:145], v1 offset0:96 offset1:100
    dd 0xd8e07470, 0x92000001    ; 03080: ds_load_2addr_stride64_b32 v[146:147], v1 offset0:112 offset1:116
    dd 0xd8e00c08, 0x94000001    ; 03088: ds_load_2addr_stride64_b32 v[148:149], v1 offset0:8 offset1:12
    dd 0xd8e01c18, 0x96000001    ; 03090: ds_load_2addr_stride64_b32 v[150:151], v1 offset0:24 offset1:28
    dd 0xd8e02c28, 0x98000001    ; 03098: ds_load_2addr_stride64_b32 v[152:153], v1 offset0:40 offset1:44
    dd 0xd8e03c38, 0x9a000001    ; 030a0: ds_load_2addr_stride64_b32 v[154:155], v1 offset0:56 offset1:60
    dd 0xd8e04c48, 0x9c000001    ; 030a8: ds_load_2addr_stride64_b32 v[156:157], v1 offset0:72 offset1:76
    dd 0xd8e05c58, 0x9e000001    ; 030b0: ds_load_2addr_stride64_b32 v[158:159], v1 offset0:88 offset1:92
    dd 0xd8e06c68, 0xa0000001    ; 030b8: ds_load_2addr_stride64_b32 v[160:161], v1 offset0:104 offset1:108
    dd 0xbf880f9f    ; 030c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07c78, 0xa8000001    ; 030c4: ds_load_2addr_stride64_b32 v[168:169], v1 offset0:120 offset1:124
    dd 0xbfc6000f    ; 030cc: s_wait_dscnt 0xf
    dd 0xc9090a80, 0x85850880    ; 030d0: v_dual_add_f32 v133, 0, v133 :: v_dual_add_f32 v132, 0, v132
    dd 0xbfc6000e    ; 030d8: s_wait_dscnt 0xe
    dd 0xbf870131    ; 030dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xc9090f85, 0x85850d84    ; 030e0: v_dual_add_f32 v133, v133, v135 :: v_dual_add_f32 v132, v132, v134
    dd 0xbfc60007    ; 030e8: s_wait_dscnt 0x7
    dd 0xc9092a80, 0x86872880    ; 030ec: v_dual_add_f32 v134, 0, v149 :: v_dual_add_f32 v135, 0, v148
    dd 0xc9091184, 0x84851385    ; 030f4: v_dual_add_f32 v132, v132, v136 :: v_dual_add_f32 v133, v133, v137
    dd 0xbfc60006    ; 030fc: s_wait_dscnt 0x6
    dd 0xbf870112    ; 03100: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9092f86, 0x86872d87    ; 03104: v_dual_add_f32 v134, v134, v151 :: v_dual_add_f32 v135, v135, v150
    dd 0xc9091584, 0x84851785    ; 0310c: v_dual_add_f32 v132, v132, v138 :: v_dual_add_f32 v133, v133, v139
    dd 0xbfc60005    ; 03114: s_wait_dscnt 0x5
    dd 0xbf870112    ; 03118: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9093386, 0x86873187    ; 0311c: v_dual_add_f32 v134, v134, v153 :: v_dual_add_f32 v135, v135, v152
    dd 0xc9091984, 0x84851b85    ; 03124: v_dual_add_f32 v132, v132, v140 :: v_dual_add_f32 v133, v133, v141
    dd 0xbfc60004    ; 0312c: s_wait_dscnt 0x4
    dd 0xbf870112    ; 03130: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9093786, 0x86873587    ; 03134: v_dual_add_f32 v134, v134, v155 :: v_dual_add_f32 v135, v135, v154
    dd 0xc9091d84, 0x84851f85    ; 0313c: v_dual_add_f32 v132, v132, v142 :: v_dual_add_f32 v133, v133, v143
    dd 0xbfc60003    ; 03144: s_wait_dscnt 0x3
    dd 0xbf870112    ; 03148: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9093b86, 0x86873987    ; 0314c: v_dual_add_f32 v134, v134, v157 :: v_dual_add_f32 v135, v135, v156
    dd 0xc9092184, 0x84852385    ; 03154: v_dual_add_f32 v132, v132, v144 :: v_dual_add_f32 v133, v133, v145
    dd 0xbfc60002    ; 0315c: s_wait_dscnt 0x2
    dd 0xbf870112    ; 03160: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9093f86, 0x86873d87    ; 03164: v_dual_add_f32 v134, v134, v159 :: v_dual_add_f32 v135, v135, v158
    dd 0xc9092584, 0x84852785    ; 0316c: v_dual_add_f32 v132, v132, v146 :: v_dual_add_f32 v133, v133, v147
    dd 0xbfc60001    ; 03174: s_wait_dscnt 0x1
    dd 0xbf870002    ; 03178: s_delay_alu instid0(VALU_DEP_2)
    dd 0xc9094386, 0x86874187    ; 0317c: v_dual_add_f32 v134, v134, v161 :: v_dual_add_f32 v135, v135, v160
    dd 0xbf881f9f    ; 03184: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 03188: s_clause 0x1
    dd 0xee06807c, 0x42000000, 0x00000082    ; 0318c: global_store_b32 v[130:131], v132, off
    dd 0xee06807c, 0x42800000, 0x00004082    ; 03198: global_store_b32 v[130:131], v133, off offset:64
    dd 0xbfc60000    ; 031a4: s_wait_dscnt 0x0
    dd 0xbfc50000    ; 031a8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 031ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc9095386, 0x84855187    ; 031b0: v_dual_add_f32 v132, v134, v169 :: v_dual_add_f32 v133, v135, v168
    dd 0xbf880f9f    ; 031b8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 031bc: s_clause 0x1
    dd 0xee06807c, 0x42000000, 0x0000c082    ; 031c0: global_store_b32 v[130:131], v132, off offset:192
    dd 0xee06807c, 0x42800000, 0x00008082    ; 031cc: global_store_b32 v[130:131], v133, off offset:128
    dd 0xbfc50000    ; 031d8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 031dc: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 031e0: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 031e4: s_barrier_signal -1
    dd 0xbf88ff83    ; 031e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4b054a90    ; 031ec: v_add_nc_u32_e32 v130, 16, v165
    dd 0xbf870001    ; 031f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c990414    ; 031f4: v_cmp_gt_u32_e32 vcc_lo, s20, v130
    dd 0xbf94ffff    ; 031f8: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 031fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd838e0c0, 0x006968a4    ; 03200: ds_store_2addr_b32 v164, v104, v105 offset0:192 offset1:224
    dd 0xd8382000, 0x007b7aa2    ; 03208: ds_store_2addr_b32 v162, v122, v123 offset1:32
    dd 0xd8386040, 0x007d7ca2    ; 03210: ds_store_2addr_b32 v162, v124, v125 offset0:64 offset1:96
    dd 0xd838a080, 0x007f7ea2    ; 03218: ds_store_2addr_b32 v162, v126, v127 offset0:128 offset1:160
    dd 0xd838e0c0, 0x008180a2    ; 03220: ds_store_2addr_b32 v162, v128, v129 offset0:192 offset1:224
    dd 0xd8382000, 0x007372a7    ; 03228: ds_store_2addr_b32 v167, v114, v115 offset1:32
    dd 0xd8386040, 0x007574a7    ; 03230: ds_store_2addr_b32 v167, v116, v117 offset0:64 offset1:96
    dd 0xd838a080, 0x007776a7    ; 03238: ds_store_2addr_b32 v167, v118, v119 offset0:128 offset1:160
    dd 0xd838e0c0, 0x007978a7    ; 03240: ds_store_2addr_b32 v167, v120, v121 offset0:192 offset1:224
    dd 0xd8382000, 0x006b6aa6    ; 03248: ds_store_2addr_b32 v166, v106, v107 offset1:32
    dd 0xd8386040, 0x006d6ca6    ; 03250: ds_store_2addr_b32 v166, v108, v109 offset0:64 offset1:96
    dd 0xd838a080, 0x006f6ea6    ; 03258: ds_store_2addr_b32 v166, v110, v111 offset0:128 offset1:160
    dd 0xd838e0c0, 0x007170a6    ; 03260: ds_store_2addr_b32 v166, v112, v113 offset0:192 offset1:224
    dd 0xd8382000, 0x006362a4    ; 03268: ds_store_2addr_b32 v164, v98, v99 offset1:32
    dd 0xd8386040, 0x006564a4    ; 03270: ds_store_2addr_b32 v164, v100, v101 offset0:64 offset1:96
    dd 0xd838a080, 0x006766a4    ; 03278: ds_store_2addr_b32 v164, v102, v103 offset0:128 offset1:160
    dd 0xbfc60000    ; 03280: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03284: s_barrier_signal -1
    dd 0xbf94ffff    ; 03288: s_barrier_wait 0xffff
    dd 0xbe80206a    ; 0328c: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5006d    ; 03290: s_cbranch_execz 109
    dd 0xbf88ff8b    ; 03294: s_wait_alu depctr_vm_vsrc(2)
    dd 0xd6350062, 0x0401ff82, 0x00007e40    ; 03298: v_mad_u32 v98, v130, 0x7e40, v0
    dd 0x7ec60280    ; 032a4: v_mov_b32_e32 v99, 0
    dd 0xbf88ff87    ; 032a8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8e00400, 0x64000001    ; 032ac: ds_load_2addr_stride64_b32 v[100:101], v1 offset1:4
    dd 0xbf88ff87    ; 032b4: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8e01410, 0x66000001    ; 032b8: ds_load_2addr_stride64_b32 v[102:103], v1 offset0:16 offset1:20
    dd 0xd8e02420, 0x68000001    ; 032c0: ds_load_2addr_stride64_b32 v[104:105], v1 offset0:32 offset1:36
    dd 0xd8e03430, 0x6a000001    ; 032c8: ds_load_2addr_stride64_b32 v[106:107], v1 offset0:48 offset1:52
    dd 0xd8e04440, 0x6c000001    ; 032d0: ds_load_2addr_stride64_b32 v[108:109], v1 offset0:64 offset1:68
    dd 0xd8e05450, 0x6e000001    ; 032d8: ds_load_2addr_stride64_b32 v[110:111], v1 offset0:80 offset1:84
    dd 0xd6520062, 0x00410562    ; 032e0: v_lshl_add_u64 v[98:99], v[98:99], 2, s[16:17]
    dd 0xd8e06460, 0x70000001    ; 032e8: ds_load_2addr_stride64_b32 v[112:113], v1 offset0:96 offset1:100
    dd 0xd8e07470, 0x72000001    ; 032f0: ds_load_2addr_stride64_b32 v[114:115], v1 offset0:112 offset1:116
    dd 0xd8e00c08, 0x74000001    ; 032f8: ds_load_2addr_stride64_b32 v[116:117], v1 offset0:8 offset1:12
    dd 0xd8e01c18, 0x76000001    ; 03300: ds_load_2addr_stride64_b32 v[118:119], v1 offset0:24 offset1:28
    dd 0xd8e02c28, 0x78000001    ; 03308: ds_load_2addr_stride64_b32 v[120:121], v1 offset0:40 offset1:44
    dd 0xd8e03c38, 0x7a000001    ; 03310: ds_load_2addr_stride64_b32 v[122:123], v1 offset0:56 offset1:60
    dd 0xd8e04c48, 0x7c000001    ; 03318: ds_load_2addr_stride64_b32 v[124:125], v1 offset0:72 offset1:76
    dd 0xd8e05c58, 0x7e000001    ; 03320: ds_load_2addr_stride64_b32 v[126:127], v1 offset0:88 offset1:92
    dd 0xd8e06c68, 0x80000001    ; 03328: ds_load_2addr_stride64_b32 v[128:129], v1 offset0:104 offset1:108
    dd 0xbf882f9f    ; 03330: s_wait_alu depctr_va_vdst(2)
    dd 0xd8e07c78, 0x82000001    ; 03334: ds_load_2addr_stride64_b32 v[130:131], v1 offset0:120 offset1:124
    dd 0xbfc6000f    ; 0333c: s_wait_dscnt 0xf
    dd 0xc908ca80, 0x6564c880    ; 03340: v_dual_add_f32 v101, 0, v101 :: v_dual_add_f32 v100, 0, v100
    dd 0xbfc6000e    ; 03348: s_wait_dscnt 0xe
    dd 0xbf870131    ; 0334c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xc908cf65, 0x6564cd64    ; 03350: v_dual_add_f32 v101, v101, v103 :: v_dual_add_f32 v100, v100, v102
    dd 0xbfc60007    ; 03358: s_wait_dscnt 0x7
    dd 0xc908ea80, 0x6666e880    ; 0335c: v_dual_add_f32 v102, 0, v117 :: v_dual_add_f32 v103, 0, v116
    dd 0xc908d164, 0x6464d365    ; 03364: v_dual_add_f32 v100, v100, v104 :: v_dual_add_f32 v101, v101, v105
    dd 0xbfc60006    ; 0336c: s_wait_dscnt 0x6
    dd 0xbf870112    ; 03370: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908ef66, 0x6666ed67    ; 03374: v_dual_add_f32 v102, v102, v119 :: v_dual_add_f32 v103, v103, v118
    dd 0xc908d564, 0x6464d765    ; 0337c: v_dual_add_f32 v100, v100, v106 :: v_dual_add_f32 v101, v101, v107
    dd 0xbfc60005    ; 03384: s_wait_dscnt 0x5
    dd 0xbf870112    ; 03388: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908f366, 0x6666f167    ; 0338c: v_dual_add_f32 v102, v102, v121 :: v_dual_add_f32 v103, v103, v120
    dd 0xc908d964, 0x6464db65    ; 03394: v_dual_add_f32 v100, v100, v108 :: v_dual_add_f32 v101, v101, v109
    dd 0xbfc60004    ; 0339c: s_wait_dscnt 0x4
    dd 0xbf870112    ; 033a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908f766, 0x6666f567    ; 033a4: v_dual_add_f32 v102, v102, v123 :: v_dual_add_f32 v103, v103, v122
    dd 0xc908dd64, 0x6464df65    ; 033ac: v_dual_add_f32 v100, v100, v110 :: v_dual_add_f32 v101, v101, v111
    dd 0xbfc60003    ; 033b4: s_wait_dscnt 0x3
    dd 0xbf870112    ; 033b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908fb66, 0x6666f967    ; 033bc: v_dual_add_f32 v102, v102, v125 :: v_dual_add_f32 v103, v103, v124
    dd 0xc908e164, 0x6464e365    ; 033c4: v_dual_add_f32 v100, v100, v112 :: v_dual_add_f32 v101, v101, v113
    dd 0xbfc60002    ; 033cc: s_wait_dscnt 0x2
    dd 0xbf870112    ; 033d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908ff66, 0x6666fd67    ; 033d4: v_dual_add_f32 v102, v102, v127 :: v_dual_add_f32 v103, v103, v126
    dd 0xc908e564, 0x6464e765    ; 033dc: v_dual_add_f32 v100, v100, v114 :: v_dual_add_f32 v101, v101, v115
    dd 0xbfc60001    ; 033e4: s_wait_dscnt 0x1
    dd 0xbf870002    ; 033e8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xc9090366, 0x66670167    ; 033ec: v_dual_add_f32 v102, v102, v129 :: v_dual_add_f32 v103, v103, v128
    dd 0xbf881f9f    ; 033f4: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 033f8: s_clause 0x1
    dd 0xee06807c, 0x32000000, 0x00000062    ; 033fc: global_store_b32 v[98:99], v100, off
    dd 0xee06807c, 0x32800000, 0x00004062    ; 03408: global_store_b32 v[98:99], v101, off offset:64
    dd 0xbfc60000    ; 03414: s_wait_dscnt 0x0
    dd 0xbfc50000    ; 03418: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0341c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc9090766, 0x64650567    ; 03420: v_dual_add_f32 v100, v102, v131 :: v_dual_add_f32 v101, v103, v130
    dd 0xbf880f9f    ; 03428: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0342c: s_clause 0x1
    dd 0xee06807c, 0x32000000, 0x0000c062    ; 03430: global_store_b32 v[98:99], v100, off offset:192
    dd 0xee06807c, 0x32800000, 0x00008062    ; 0343c: global_store_b32 v[98:99], v101, off offset:128
    dd 0xbfc50000    ; 03448: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0344c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 03450: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 03454: s_barrier_signal -1
    dd 0xbf88ff83    ; 03458: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4ac944ff, 0x00000400    ; 0345c: v_add_nc_u32_e32 v100, 0x400, v162
    dd 0x4ac744ff, 0x00000800    ; 03464: v_add_nc_u32_e32 v99, 0x800, v162
    dd 0xbe8000ff, 0x00000c00    ; 0346c: s_mov_b32 s0, 0xc00
    dd 0xbf870099    ; 03474: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410000, 0x00a200a0, 0x6500a562    ; 03478: v_dual_add_nc_u32 v98, s0, v162 :: v_dual_add_nc_u32 v101, 32, v165
    dd 0x7c98ca14    ; 03484: v_cmp_gt_u32_e32 vcc_lo, s20, v101
    dd 0xbf94ffff    ; 03488: s_barrier_wait 0xffff
    dd 0xbf881f9f    ; 0348c: s_wait_alu depctr_va_vdst(1)
    dd 0xd838e0c0, 0x00494862    ; 03490: ds_store_2addr_b32 v98, v72, v73 offset0:192 offset1:224
    dd 0xd8382000, 0x005b5aa2    ; 03498: ds_store_2addr_b32 v162, v90, v91 offset1:32
    dd 0xd8386040, 0x005d5ca2    ; 034a0: ds_store_2addr_b32 v162, v92, v93 offset0:64 offset1:96
    dd 0xd838a080, 0x005f5ea2    ; 034a8: ds_store_2addr_b32 v162, v94, v95 offset0:128 offset1:160
    dd 0xd838e0c0, 0x006160a2    ; 034b0: ds_store_2addr_b32 v162, v96, v97 offset0:192 offset1:224
    dd 0xd8382000, 0x00535264    ; 034b8: ds_store_2addr_b32 v100, v82, v83 offset1:32
    dd 0xd8386040, 0x00555464    ; 034c0: ds_store_2addr_b32 v100, v84, v85 offset0:64 offset1:96
    dd 0xd838a080, 0x00575664    ; 034c8: ds_store_2addr_b32 v100, v86, v87 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00595864    ; 034d0: ds_store_2addr_b32 v100, v88, v89 offset0:192 offset1:224
    dd 0xd8382000, 0x004b4a63    ; 034d8: ds_store_2addr_b32 v99, v74, v75 offset1:32
    dd 0xd8386040, 0x004d4c63    ; 034e0: ds_store_2addr_b32 v99, v76, v77 offset0:64 offset1:96
    dd 0xd838a080, 0x004f4e63    ; 034e8: ds_store_2addr_b32 v99, v78, v79 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00515063    ; 034f0: ds_store_2addr_b32 v99, v80, v81 offset0:192 offset1:224
    dd 0xd8382000, 0x00434262    ; 034f8: ds_store_2addr_b32 v98, v66, v67 offset1:32
    dd 0xd8386040, 0x00454462    ; 03500: ds_store_2addr_b32 v98, v68, v69 offset0:64 offset1:96
    dd 0xd838a080, 0x00474662    ; 03508: ds_store_2addr_b32 v98, v70, v71 offset0:128 offset1:160
    dd 0xbfc60000    ; 03510: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03514: s_barrier_signal -1
    dd 0xbf94ffff    ; 03518: s_barrier_wait 0xffff
    dd 0xbe80206a    ; 0351c: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5006c    ; 03520: s_cbranch_execz 108
    dd 0xbf88ff8b    ; 03524: s_wait_alu depctr_vm_vsrc(2)
    dd 0xd6350042, 0x0401ff65, 0x00007e40    ; 03528: v_mad_u32 v66, v101, 0x7e40, v0
    dd 0x7e860280    ; 03534: v_mov_b32_e32 v67, 0
    dd 0xbf88ff87    ; 03538: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8e00400, 0x44000001    ; 0353c: ds_load_2addr_stride64_b32 v[68:69], v1 offset1:4
    dd 0xbf88ff87    ; 03544: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8e01410, 0x46000001    ; 03548: ds_load_2addr_stride64_b32 v[70:71], v1 offset0:16 offset1:20
    dd 0xd8e02420, 0x48000001    ; 03550: ds_load_2addr_stride64_b32 v[72:73], v1 offset0:32 offset1:36
    dd 0xd8e03430, 0x4a000001    ; 03558: ds_load_2addr_stride64_b32 v[74:75], v1 offset0:48 offset1:52
    dd 0xd8e04440, 0x4c000001    ; 03560: ds_load_2addr_stride64_b32 v[76:77], v1 offset0:64 offset1:68
    dd 0xd8e05450, 0x4e000001    ; 03568: ds_load_2addr_stride64_b32 v[78:79], v1 offset0:80 offset1:84
    dd 0xd6520042, 0x00410542    ; 03570: v_lshl_add_u64 v[66:67], v[66:67], 2, s[16:17]
    dd 0xd8e06460, 0x50000001    ; 03578: ds_load_2addr_stride64_b32 v[80:81], v1 offset0:96 offset1:100
    dd 0xd8e07470, 0x52000001    ; 03580: ds_load_2addr_stride64_b32 v[82:83], v1 offset0:112 offset1:116
    dd 0xd8e00c08, 0x54000001    ; 03588: ds_load_2addr_stride64_b32 v[84:85], v1 offset0:8 offset1:12
    dd 0xd8e01c18, 0x56000001    ; 03590: ds_load_2addr_stride64_b32 v[86:87], v1 offset0:24 offset1:28
    dd 0xd8e02c28, 0x58000001    ; 03598: ds_load_2addr_stride64_b32 v[88:89], v1 offset0:40 offset1:44
    dd 0xd8e03c38, 0x5a000001    ; 035a0: ds_load_2addr_stride64_b32 v[90:91], v1 offset0:56 offset1:60
    dd 0xd8e04c48, 0x5c000001    ; 035a8: ds_load_2addr_stride64_b32 v[92:93], v1 offset0:72 offset1:76
    dd 0xd8e05c58, 0x5e000001    ; 035b0: ds_load_2addr_stride64_b32 v[94:95], v1 offset0:88 offset1:92
    dd 0xd8e06c68, 0x60000001    ; 035b8: ds_load_2addr_stride64_b32 v[96:97], v1 offset0:104 offset1:108
    dd 0xd8e07c78, 0x66000001    ; 035c0: ds_load_2addr_stride64_b32 v[102:103], v1 offset0:120 offset1:124
    dd 0xbfc6000f    ; 035c8: s_wait_dscnt 0xf
    dd 0xc9088a80, 0x45448880    ; 035cc: v_dual_add_f32 v69, 0, v69 :: v_dual_add_f32 v68, 0, v68
    dd 0xbfc6000e    ; 035d4: s_wait_dscnt 0xe
    dd 0xbf870131    ; 035d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xc9088f45, 0x45448d44    ; 035dc: v_dual_add_f32 v69, v69, v71 :: v_dual_add_f32 v68, v68, v70
    dd 0xbfc60007    ; 035e4: s_wait_dscnt 0x7
    dd 0xc908aa80, 0x4646a880    ; 035e8: v_dual_add_f32 v70, 0, v85 :: v_dual_add_f32 v71, 0, v84
    dd 0xc9089144, 0x44449345    ; 035f0: v_dual_add_f32 v68, v68, v72 :: v_dual_add_f32 v69, v69, v73
    dd 0xbfc60006    ; 035f8: s_wait_dscnt 0x6
    dd 0xbf870112    ; 035fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908af46, 0x4646ad47    ; 03600: v_dual_add_f32 v70, v70, v87 :: v_dual_add_f32 v71, v71, v86
    dd 0xc9089544, 0x44449745    ; 03608: v_dual_add_f32 v68, v68, v74 :: v_dual_add_f32 v69, v69, v75
    dd 0xbfc60005    ; 03610: s_wait_dscnt 0x5
    dd 0xbf870112    ; 03614: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908b346, 0x4646b147    ; 03618: v_dual_add_f32 v70, v70, v89 :: v_dual_add_f32 v71, v71, v88
    dd 0xc9089944, 0x44449b45    ; 03620: v_dual_add_f32 v68, v68, v76 :: v_dual_add_f32 v69, v69, v77
    dd 0xbfc60004    ; 03628: s_wait_dscnt 0x4
    dd 0xbf870112    ; 0362c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908b746, 0x4646b547    ; 03630: v_dual_add_f32 v70, v70, v91 :: v_dual_add_f32 v71, v71, v90
    dd 0xc9089d44, 0x44449f45    ; 03638: v_dual_add_f32 v68, v68, v78 :: v_dual_add_f32 v69, v69, v79
    dd 0xbfc60003    ; 03640: s_wait_dscnt 0x3
    dd 0xbf870112    ; 03644: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908bb46, 0x4646b947    ; 03648: v_dual_add_f32 v70, v70, v93 :: v_dual_add_f32 v71, v71, v92
    dd 0xc908a144, 0x4444a345    ; 03650: v_dual_add_f32 v68, v68, v80 :: v_dual_add_f32 v69, v69, v81
    dd 0xbfc60002    ; 03658: s_wait_dscnt 0x2
    dd 0xbf870112    ; 0365c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908bf46, 0x4646bd47    ; 03660: v_dual_add_f32 v70, v70, v95 :: v_dual_add_f32 v71, v71, v94
    dd 0xc908a544, 0x4444a745    ; 03668: v_dual_add_f32 v68, v68, v82 :: v_dual_add_f32 v69, v69, v83
    dd 0xbfc60001    ; 03670: s_wait_dscnt 0x1
    dd 0xbf870002    ; 03674: s_delay_alu instid0(VALU_DEP_2)
    dd 0xc908c346, 0x4646c147    ; 03678: v_dual_add_f32 v70, v70, v97 :: v_dual_add_f32 v71, v71, v96
    dd 0xbf881f9f    ; 03680: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 03684: s_clause 0x1
    dd 0xee06807c, 0x22000000, 0x00000042    ; 03688: global_store_b32 v[66:67], v68, off
    dd 0xee06807c, 0x22800000, 0x00004042    ; 03694: global_store_b32 v[66:67], v69, off offset:64
    dd 0xbfc60000    ; 036a0: s_wait_dscnt 0x0
    dd 0xbfc50000    ; 036a4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 036a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc908cf46, 0x4444cd47    ; 036ac: v_dual_add_f32 v68, v70, v103 :: v_dual_add_f32 v69, v71, v102
    dd 0xbf880f9f    ; 036b4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 036b8: s_clause 0x1
    dd 0xee06807c, 0x22000000, 0x0000c042    ; 036bc: global_store_b32 v[66:67], v68, off offset:192
    dd 0xee06807c, 0x22800000, 0x00008042    ; 036c8: global_store_b32 v[66:67], v69, off offset:128
    dd 0xbfc50000    ; 036d4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 036d8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 036dc: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 036e0: s_barrier_signal -1
    dd 0xbf88ff83    ; 036e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a854ab0    ; 036e8: v_add_nc_u32_e32 v66, 48, v165
    dd 0xbf870001    ; 036ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c988414    ; 036f0: v_cmp_gt_u32_e32 vcc_lo, s20, v66
    dd 0xbf94ffff    ; 036f4: s_barrier_wait 0xffff
    dd 0xd838e0c0, 0x00292862    ; 036f8: ds_store_2addr_b32 v98, v40, v41 offset0:192 offset1:224
    dd 0xd8382000, 0x003b3aa2    ; 03700: ds_store_2addr_b32 v162, v58, v59 offset1:32
    dd 0xd8386040, 0x003d3ca2    ; 03708: ds_store_2addr_b32 v162, v60, v61 offset0:64 offset1:96
    dd 0xd838a080, 0x003f3ea2    ; 03710: ds_store_2addr_b32 v162, v62, v63 offset0:128 offset1:160
    dd 0xd838e0c0, 0x004140a2    ; 03718: ds_store_2addr_b32 v162, v64, v65 offset0:192 offset1:224
    dd 0xd8382000, 0x00333264    ; 03720: ds_store_2addr_b32 v100, v50, v51 offset1:32
    dd 0xd8386040, 0x00353464    ; 03728: ds_store_2addr_b32 v100, v52, v53 offset0:64 offset1:96
    dd 0xd838a080, 0x00373664    ; 03730: ds_store_2addr_b32 v100, v54, v55 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00393864    ; 03738: ds_store_2addr_b32 v100, v56, v57 offset0:192 offset1:224
    dd 0xd8382000, 0x002b2a63    ; 03740: ds_store_2addr_b32 v99, v42, v43 offset1:32
    dd 0xd8386040, 0x002d2c63    ; 03748: ds_store_2addr_b32 v99, v44, v45 offset0:64 offset1:96
    dd 0xd838a080, 0x002f2e63    ; 03750: ds_store_2addr_b32 v99, v46, v47 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00313063    ; 03758: ds_store_2addr_b32 v99, v48, v49 offset0:192 offset1:224
    dd 0xd8382000, 0x00232262    ; 03760: ds_store_2addr_b32 v98, v34, v35 offset1:32
    dd 0xd8386040, 0x00252462    ; 03768: ds_store_2addr_b32 v98, v36, v37 offset0:64 offset1:96
    dd 0xd838a080, 0x00272662    ; 03770: ds_store_2addr_b32 v98, v38, v39 offset0:128 offset1:160
    dd 0xbfc60000    ; 03778: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0377c: s_barrier_signal -1
    dd 0xbf94ffff    ; 03780: s_barrier_wait 0xffff
    dd 0xbe80206a    ; 03784: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5006d    ; 03788: s_cbranch_execz 109
    dd 0xbf88ff8b    ; 0378c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xd6350022, 0x0401ff42, 0x00007e40    ; 03790: v_mad_u32 v34, v66, 0x7e40, v0
    dd 0x7e460280    ; 0379c: v_mov_b32_e32 v35, 0
    dd 0xbf88ff87    ; 037a0: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8e00400, 0x24000001    ; 037a4: ds_load_2addr_stride64_b32 v[36:37], v1 offset1:4
    dd 0xbf88ff87    ; 037ac: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8e01410, 0x26000001    ; 037b0: ds_load_2addr_stride64_b32 v[38:39], v1 offset0:16 offset1:20
    dd 0xd8e02420, 0x28000001    ; 037b8: ds_load_2addr_stride64_b32 v[40:41], v1 offset0:32 offset1:36
    dd 0xd8e03430, 0x2a000001    ; 037c0: ds_load_2addr_stride64_b32 v[42:43], v1 offset0:48 offset1:52
    dd 0xd8e04440, 0x2c000001    ; 037c8: ds_load_2addr_stride64_b32 v[44:45], v1 offset0:64 offset1:68
    dd 0xd8e05450, 0x2e000001    ; 037d0: ds_load_2addr_stride64_b32 v[46:47], v1 offset0:80 offset1:84
    dd 0xd6520022, 0x00410522    ; 037d8: v_lshl_add_u64 v[34:35], v[34:35], 2, s[16:17]
    dd 0xd8e06460, 0x30000001    ; 037e0: ds_load_2addr_stride64_b32 v[48:49], v1 offset0:96 offset1:100
    dd 0xd8e07470, 0x32000001    ; 037e8: ds_load_2addr_stride64_b32 v[50:51], v1 offset0:112 offset1:116
    dd 0xd8e00c08, 0x34000001    ; 037f0: ds_load_2addr_stride64_b32 v[52:53], v1 offset0:8 offset1:12
    dd 0xd8e01c18, 0x36000001    ; 037f8: ds_load_2addr_stride64_b32 v[54:55], v1 offset0:24 offset1:28
    dd 0xd8e02c28, 0x38000001    ; 03800: ds_load_2addr_stride64_b32 v[56:57], v1 offset0:40 offset1:44
    dd 0xd8e03c38, 0x3a000001    ; 03808: ds_load_2addr_stride64_b32 v[58:59], v1 offset0:56 offset1:60
    dd 0xd8e04c48, 0x3c000001    ; 03810: ds_load_2addr_stride64_b32 v[60:61], v1 offset0:72 offset1:76
    dd 0xd8e05c58, 0x3e000001    ; 03818: ds_load_2addr_stride64_b32 v[62:63], v1 offset0:88 offset1:92
    dd 0xd8e06c68, 0x40000001    ; 03820: ds_load_2addr_stride64_b32 v[64:65], v1 offset0:104 offset1:108
    dd 0xbf882f9f    ; 03828: s_wait_alu depctr_va_vdst(2)
    dd 0xd8e07c78, 0x42000001    ; 0382c: ds_load_2addr_stride64_b32 v[66:67], v1 offset0:120 offset1:124
    dd 0xbfc6000f    ; 03834: s_wait_dscnt 0xf
    dd 0xc9084a80, 0x25244880    ; 03838: v_dual_add_f32 v37, 0, v37 :: v_dual_add_f32 v36, 0, v36
    dd 0xbfc6000e    ; 03840: s_wait_dscnt 0xe
    dd 0xbf870131    ; 03844: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xc9084f25, 0x25244d24    ; 03848: v_dual_add_f32 v37, v37, v39 :: v_dual_add_f32 v36, v36, v38
    dd 0xbfc60007    ; 03850: s_wait_dscnt 0x7
    dd 0xc9086a80, 0x26266880    ; 03854: v_dual_add_f32 v38, 0, v53 :: v_dual_add_f32 v39, 0, v52
    dd 0xc9085124, 0x24245325    ; 0385c: v_dual_add_f32 v36, v36, v40 :: v_dual_add_f32 v37, v37, v41
    dd 0xbfc60006    ; 03864: s_wait_dscnt 0x6
    dd 0xbf870112    ; 03868: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9086f26, 0x26266d27    ; 0386c: v_dual_add_f32 v38, v38, v55 :: v_dual_add_f32 v39, v39, v54
    dd 0xc9085524, 0x24245725    ; 03874: v_dual_add_f32 v36, v36, v42 :: v_dual_add_f32 v37, v37, v43
    dd 0xbfc60005    ; 0387c: s_wait_dscnt 0x5
    dd 0xbf870112    ; 03880: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9087326, 0x26267127    ; 03884: v_dual_add_f32 v38, v38, v57 :: v_dual_add_f32 v39, v39, v56
    dd 0xc9085924, 0x24245b25    ; 0388c: v_dual_add_f32 v36, v36, v44 :: v_dual_add_f32 v37, v37, v45
    dd 0xbfc60004    ; 03894: s_wait_dscnt 0x4
    dd 0xbf870112    ; 03898: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9087726, 0x26267527    ; 0389c: v_dual_add_f32 v38, v38, v59 :: v_dual_add_f32 v39, v39, v58
    dd 0xc9085d24, 0x24245f25    ; 038a4: v_dual_add_f32 v36, v36, v46 :: v_dual_add_f32 v37, v37, v47
    dd 0xbfc60003    ; 038ac: s_wait_dscnt 0x3
    dd 0xbf870112    ; 038b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9087b26, 0x26267927    ; 038b4: v_dual_add_f32 v38, v38, v61 :: v_dual_add_f32 v39, v39, v60
    dd 0xc9086124, 0x24246325    ; 038bc: v_dual_add_f32 v36, v36, v48 :: v_dual_add_f32 v37, v37, v49
    dd 0xbfc60002    ; 038c4: s_wait_dscnt 0x2
    dd 0xbf870112    ; 038c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9087f26, 0x26267d27    ; 038cc: v_dual_add_f32 v38, v38, v63 :: v_dual_add_f32 v39, v39, v62
    dd 0xc9086524, 0x24246725    ; 038d4: v_dual_add_f32 v36, v36, v50 :: v_dual_add_f32 v37, v37, v51
    dd 0xbfc60001    ; 038dc: s_wait_dscnt 0x1
    dd 0xbf870002    ; 038e0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xc9088326, 0x26268127    ; 038e4: v_dual_add_f32 v38, v38, v65 :: v_dual_add_f32 v39, v39, v64
    dd 0xbf881f9f    ; 038ec: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 038f0: s_clause 0x1
    dd 0xee06807c, 0x12000000, 0x00000022    ; 038f4: global_store_b32 v[34:35], v36, off
    dd 0xee06807c, 0x12800000, 0x00004022    ; 03900: global_store_b32 v[34:35], v37, off offset:64
    dd 0xbfc60000    ; 0390c: s_wait_dscnt 0x0
    dd 0xbfc50000    ; 03910: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 03914: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc9088726, 0x24248527    ; 03918: v_dual_add_f32 v36, v38, v67 :: v_dual_add_f32 v37, v39, v66
    dd 0xbf880f9f    ; 03920: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 03924: s_clause 0x1
    dd 0xee06807c, 0x12000000, 0x0000c022    ; 03928: global_store_b32 v[34:35], v36, off offset:192
    dd 0xee06807c, 0x12800000, 0x00008022    ; 03934: global_store_b32 v[34:35], v37, off offset:128
    dd 0xbfc50000    ; 03940: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03944: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 03948: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 0394c: s_barrier_signal -1
    dd 0xbf88ff83    ; 03950: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a4744ff, 0x00000400    ; 03954: v_add_nc_u32_e32 v35, 0x400, v162
    dd 0x4a4944ff, 0x00000800    ; 0395c: v_add_nc_u32_e32 v36, 0x800, v162
    dd 0xbe8000ff, 0x00000c00    ; 03964: s_mov_b32 s0, 0xc00
    dd 0xbf870099    ; 0396c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410000, 0x00a200c0, 0x2200a525    ; 03970: v_dual_add_nc_u32 v37, s0, v162 :: v_dual_add_nc_u32 v34, 64, v165
    dd 0x7c984414    ; 0397c: v_cmp_gt_u32_e32 vcc_lo, s20, v34
    dd 0xbf94ffff    ; 03980: s_barrier_wait 0xffff
    dd 0xbf881f9f    ; 03984: s_wait_alu depctr_va_vdst(1)
    dd 0xd838e0c0, 0x00090825    ; 03988: ds_store_2addr_b32 v37, v8, v9 offset0:192 offset1:224
    dd 0xd8382000, 0x001b1aa2    ; 03990: ds_store_2addr_b32 v162, v26, v27 offset1:32
    dd 0xd8386040, 0x001d1ca2    ; 03998: ds_store_2addr_b32 v162, v28, v29 offset0:64 offset1:96
    dd 0xd838a080, 0x001f1ea2    ; 039a0: ds_store_2addr_b32 v162, v30, v31 offset0:128 offset1:160
    dd 0xd838e0c0, 0x002120a2    ; 039a8: ds_store_2addr_b32 v162, v32, v33 offset0:192 offset1:224
    dd 0xd8382000, 0x00131223    ; 039b0: ds_store_2addr_b32 v35, v18, v19 offset1:32
    dd 0xd8386040, 0x00151423    ; 039b8: ds_store_2addr_b32 v35, v20, v21 offset0:64 offset1:96
    dd 0xd838a080, 0x00171623    ; 039c0: ds_store_2addr_b32 v35, v22, v23 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00191823    ; 039c8: ds_store_2addr_b32 v35, v24, v25 offset0:192 offset1:224
    dd 0xd8382000, 0x000b0a24    ; 039d0: ds_store_2addr_b32 v36, v10, v11 offset1:32
    dd 0xd8386040, 0x000d0c24    ; 039d8: ds_store_2addr_b32 v36, v12, v13 offset0:64 offset1:96
    dd 0xd838a080, 0x000f0e24    ; 039e0: ds_store_2addr_b32 v36, v14, v15 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00111024    ; 039e8: ds_store_2addr_b32 v36, v16, v17 offset0:192 offset1:224
    dd 0xd8382000, 0x00030225    ; 039f0: ds_store_2addr_b32 v37, v2, v3 offset1:32
    dd 0xd8386040, 0x00050425    ; 039f8: ds_store_2addr_b32 v37, v4, v5 offset0:64 offset1:96
    dd 0xd838a080, 0x00070625    ; 03a00: ds_store_2addr_b32 v37, v6, v7 offset0:128 offset1:160
    dd 0xbfc60000    ; 03a08: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03a0c: s_barrier_signal -1
    dd 0xbf94ffff    ; 03a10: s_barrier_wait 0xffff
    dd 0xbe80206a    ; 03a14: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5006c    ; 03a18: s_cbranch_execz 108
    dd 0xbf88ff8b    ; 03a1c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xd6350002, 0x0401ff22, 0x00007e40    ; 03a20: v_mad_u32 v2, v34, 0x7e40, v0
    dd 0x7e060280    ; 03a2c: v_mov_b32_e32 v3, 0
    dd 0xbf88ff87    ; 03a30: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8e00400, 0x04000001    ; 03a34: ds_load_2addr_stride64_b32 v[4:5], v1 offset1:4
    dd 0xbf88ff87    ; 03a3c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8e01410, 0x06000001    ; 03a40: ds_load_2addr_stride64_b32 v[6:7], v1 offset0:16 offset1:20
    dd 0xd8e02420, 0x08000001    ; 03a48: ds_load_2addr_stride64_b32 v[8:9], v1 offset0:32 offset1:36
    dd 0xd8e03430, 0x0a000001    ; 03a50: ds_load_2addr_stride64_b32 v[10:11], v1 offset0:48 offset1:52
    dd 0xd8e04440, 0x0c000001    ; 03a58: ds_load_2addr_stride64_b32 v[12:13], v1 offset0:64 offset1:68
    dd 0xd8e05450, 0x0e000001    ; 03a60: ds_load_2addr_stride64_b32 v[14:15], v1 offset0:80 offset1:84
    dd 0xd6520002, 0x00410502    ; 03a68: v_lshl_add_u64 v[2:3], v[2:3], 2, s[16:17]
    dd 0xd8e06460, 0x10000001    ; 03a70: ds_load_2addr_stride64_b32 v[16:17], v1 offset0:96 offset1:100
    dd 0xd8e07470, 0x12000001    ; 03a78: ds_load_2addr_stride64_b32 v[18:19], v1 offset0:112 offset1:116
    dd 0xd8e00c08, 0x14000001    ; 03a80: ds_load_2addr_stride64_b32 v[20:21], v1 offset0:8 offset1:12
    dd 0xd8e01c18, 0x16000001    ; 03a88: ds_load_2addr_stride64_b32 v[22:23], v1 offset0:24 offset1:28
    dd 0xd8e02c28, 0x18000001    ; 03a90: ds_load_2addr_stride64_b32 v[24:25], v1 offset0:40 offset1:44
    dd 0xd8e03c38, 0x1a000001    ; 03a98: ds_load_2addr_stride64_b32 v[26:27], v1 offset0:56 offset1:60
    dd 0xd8e04c48, 0x1c000001    ; 03aa0: ds_load_2addr_stride64_b32 v[28:29], v1 offset0:72 offset1:76
    dd 0xd8e05c58, 0x1e000001    ; 03aa8: ds_load_2addr_stride64_b32 v[30:31], v1 offset0:88 offset1:92
    dd 0xd8e06c68, 0x20000001    ; 03ab0: ds_load_2addr_stride64_b32 v[32:33], v1 offset0:104 offset1:108
    dd 0xbf882f83    ; 03ab8: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(0)
    dd 0xd8e07c78, 0x00000001    ; 03abc: ds_load_2addr_stride64_b32 v[0:1], v1 offset0:120 offset1:124
    dd 0xbfc6000f    ; 03ac4: s_wait_dscnt 0xf
    dd 0xc9080a80, 0x05040880    ; 03ac8: v_dual_add_f32 v5, 0, v5 :: v_dual_add_f32 v4, 0, v4
    dd 0xbfc6000e    ; 03ad0: s_wait_dscnt 0xe
    dd 0xbf870131    ; 03ad4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xc9080f05, 0x05040d04    ; 03ad8: v_dual_add_f32 v5, v5, v7 :: v_dual_add_f32 v4, v4, v6
    dd 0xbfc60007    ; 03ae0: s_wait_dscnt 0x7
    dd 0xc9082a80, 0x06062880    ; 03ae4: v_dual_add_f32 v6, 0, v21 :: v_dual_add_f32 v7, 0, v20
    dd 0xc9081104, 0x04041305    ; 03aec: v_dual_add_f32 v4, v4, v8 :: v_dual_add_f32 v5, v5, v9
    dd 0xbfc60006    ; 03af4: s_wait_dscnt 0x6
    dd 0xbf870112    ; 03af8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9082f06, 0x06062d07    ; 03afc: v_dual_add_f32 v6, v6, v23 :: v_dual_add_f32 v7, v7, v22
    dd 0xc9081504, 0x04041705    ; 03b04: v_dual_add_f32 v4, v4, v10 :: v_dual_add_f32 v5, v5, v11
    dd 0xbfc60005    ; 03b0c: s_wait_dscnt 0x5
    dd 0xbf870112    ; 03b10: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9083306, 0x06063107    ; 03b14: v_dual_add_f32 v6, v6, v25 :: v_dual_add_f32 v7, v7, v24
    dd 0xc9081904, 0x04041b05    ; 03b1c: v_dual_add_f32 v4, v4, v12 :: v_dual_add_f32 v5, v5, v13
    dd 0xbfc60004    ; 03b24: s_wait_dscnt 0x4
    dd 0xbf870112    ; 03b28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9083706, 0x06063507    ; 03b2c: v_dual_add_f32 v6, v6, v27 :: v_dual_add_f32 v7, v7, v26
    dd 0xc9081d04, 0x04041f05    ; 03b34: v_dual_add_f32 v4, v4, v14 :: v_dual_add_f32 v5, v5, v15
    dd 0xbfc60003    ; 03b3c: s_wait_dscnt 0x3
    dd 0xbf870112    ; 03b40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9083b06, 0x06063907    ; 03b44: v_dual_add_f32 v6, v6, v29 :: v_dual_add_f32 v7, v7, v28
    dd 0xc9082104, 0x04042305    ; 03b4c: v_dual_add_f32 v4, v4, v16 :: v_dual_add_f32 v5, v5, v17
    dd 0xbfc60002    ; 03b54: s_wait_dscnt 0x2
    dd 0xbf870112    ; 03b58: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9083f06, 0x06063d07    ; 03b5c: v_dual_add_f32 v6, v6, v31 :: v_dual_add_f32 v7, v7, v30
    dd 0xc9082504, 0x04042705    ; 03b64: v_dual_add_f32 v4, v4, v18 :: v_dual_add_f32 v5, v5, v19
    dd 0xbfc60001    ; 03b6c: s_wait_dscnt 0x1
    dd 0xbf870002    ; 03b70: s_delay_alu instid0(VALU_DEP_2)
    dd 0xc9084306, 0x06064107    ; 03b74: v_dual_add_f32 v6, v6, v33 :: v_dual_add_f32 v7, v7, v32
    dd 0xbf881f9f    ; 03b7c: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 03b80: s_clause 0x1
    dd 0xee06807c, 0x02000000, 0x00000002    ; 03b84: global_store_b32 v[2:3], v4, off
    dd 0xee06807c, 0x02800000, 0x00004002    ; 03b90: global_store_b32 v[2:3], v5, off offset:64
    dd 0xbfc60000    ; 03b9c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 03ba0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc9080306, 0x01000107    ; 03ba4: v_dual_add_f32 v1, v6, v1 :: v_dual_add_f32 v0, v7, v0
    dd 0xbf880f9f    ; 03bac: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 03bb0: s_clause 0x1
    dd 0xee06807c, 0x00800000, 0x0000c002    ; 03bb4: global_store_b32 v[2:3], v1, off offset:192
    dd 0xee06807c, 0x00000000, 0x00008002    ; 03bc0: global_store_b32 v[2:3], v0, off offset:128
    dd 0xbfb60003    ; 03bcc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 03bd0: s_endpgm
    dd 0x8b06ff09, 0x01ffffff    ; 03bd4: s_and_b32 s6, s9, 0x1ffffff
    dd 0xbe8d00ff, 0x00018c00    ; 03bdc: s_mov_b32 s13, 0x18c00
    dd 0x84029018    ; 03be4: s_lshl_b32 s2, s24, 16
    dd 0xb0051400    ; 03be8: s_movk_i32 s5, 0x1400
    dd 0xbe8300ff, 0x01000000    ; 03bec: s_mov_b32 s3, 0x1000000
    dd 0xbe8104a8    ; 03bf4: s_brev_b32 s1, 40
    dd 0xbe8000ff, 0x07910000    ; 03bf8: s_mov_b32 s0, 0x7910000
    dd 0x8c0fff06, 0x80000000    ; 03c00: s_or_b32 s15, s6, 0x80000000
    dd 0xbe8e0008    ; 03c08: s_mov_b32 s14, s8
    dd 0xbe86000b    ; 03c0c: s_mov_b32 s6, s11
    dd 0xbe87000b    ; 03c10: s_mov_b32 s7, s11
    dd 0xbfcb000a    ; 03c14: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c000c    ; 03c18: tensor_load_to_lds s[12:15], s[0:7]
    dd 0x7e000000    ; 03c24: v_nop
    dd 0xa98eff08, 0x00000200    ; 03c28: s_add_nc_u64 s[14:15], s[8:9], 0x200
    dd 0xbe8d00ff, 0x0002d600    ; 03c30: s_mov_b32 s13, 0x2d600
    dd 0xbe8100ff, 0x13000000    ; 03c38: s_mov_b32 s1, 0x13000000
    dd 0x8b07ff0f, 0x01ffffff    ; 03c40: s_and_b32 s7, s15, 0x1ffffff
    dd 0xbf870009    ; 03c48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c0fff07, 0x80000000    ; 03c4c: s_or_b32 s15, s7, 0x80000000
    dd 0xbe87000b    ; 03c54: s_mov_b32 s7, s11
    dd 0xbfcb000a    ; 03c58: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c000c    ; 03c5c: tensor_load_to_lds s[12:15], s[0:7]
    dd 0x7e000000    ; 03c68: v_nop
    dd 0x8b007e16    ; 03c6c: s_and_b32 s0, s22, exec_lo
    dd 0xbfa1f181    ; 03c70: s_cbranch_scc0 61825
    dd 0xbfcb0002    ; 03c74: s_wait_tensorcnt 0x2
    dd 0x8b007e17    ; 03c78: s_and_b32 s0, s23, exec_lo
    dd 0xbfa2f180    ; 03c7c: s_cbranch_scc1 61824
    dd 0xbfa0f180    ; 03c80: s_branch 61824
