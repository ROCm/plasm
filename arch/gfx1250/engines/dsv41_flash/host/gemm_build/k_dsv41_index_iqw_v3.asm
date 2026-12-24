; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; Index query projection, one record for up to 1024 rows. Records of k_dsv41_index_iqw.
; LDS 40960 B, kernarg 8 B, code 10256 B.
bits 64

    db 0x00, 0xa0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x08, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x10, 0x05, 0x00, 0x00
    db 0x08, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xf4102000, 0xf8000000    ; 00024: s_load_b64 s[0:1], s[0:1], 0x0 nv
    dd 0xbfc70000    ; 0002c: s_wait_kmcnt 0x0
    dd 0xf4000700, 0xf8000038    ; 00030: s_load_b32 s28, s[0:1], 0x38
    dd 0xbfc70000    ; 00038: s_wait_kmcnt 0x0
    dd 0xbf06801c    ; 0003c: s_cmp_eq_u32 s28, 0
    dd 0xbfa209f1    ; 00040: s_cbranch_scc1 2545
    dd 0x8b028f72    ; 00044: s_and_b32 s2, ttmp6, 15
    dd 0x9303ff72, 0x0004000c    ; 00048: s_bfe_u32 s3, ttmp6, 0x4000c
    dd 0xb884199c    ; 00050: s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x81038103    ; 00054: s_add_co_i32 s3, s3, 1
    dd 0x3604009f    ; 00058: v_and_b32_e32 v2, 31, v0
    dd 0x96030375    ; 0005c: s_mul_i32 s3, ttmp9, s3
    dd 0x32020085    ; 00060: v_lshrrev_b32_e32 v1, 5, v0
    dd 0x81020302    ; 00064: s_add_co_i32 s2, s2, s3
    dd 0xbf068004    ; 00068: s_cmp_eq_u32 s4, 0
    dd 0x981d0275    ; 0006c: s_cselect_b32 s29, ttmp9, s2
    dd 0xbf870009    ; 00070: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0aff1d, 0x00000180    ; 00074: s_cmp_lt_u32 s29, 0x180
    dd 0xbfa20245    ; 0007c: s_cbranch_scc1 581
    dd 0x8402831d    ; 00080: s_lshl_b32 s2, s29, 3
    dd 0xbf870499    ; 00084: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b02d002    ; 00088: s_and_b32 s2, s2, -16
    dd 0xb782f400    ; 0008c: s_addk_co_i32 s2, 0xf400
    dd 0xbf870009    ; 00090: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf091c02    ; 00094: s_cmp_ge_u32 s2, s28
    dd 0xbfa209db    ; 00098: s_cbranch_scc1 2523
    dd 0xcf212080, 0x0000008f, 0x06400003    ; 0009c: v_dual_mov_b32 v3, 0 :: v_dual_bitop2_b32 v6, 15, v0 bitop3:0x40
    dd 0x300a0484    ; 000a8: v_lshlrev_b32_e32 v5, 4, v2
    dd 0x7c9800ff, 0x00000100    ; 000ac: v_cmp_gt_u32_e32 vcc_lo, 0x100, v0
    dd 0x8403841d    ; 000b4: s_lshl_b32 s3, s29, 4
    dd 0xbf870483    ; 000b8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xd6570004, 0x04192003    ; 000bc: v_and_or_b32 v4, s3, 16, v6
    dd 0xbe83206a    ; 000c4: s_and_saveexec_b32 s3, vcc_lo
    dd 0xbfa501c1    ; 000c8: s_cbranch_execz 449
    dd 0xf4004100, 0xf8000040    ; 000cc: s_load_b128 s[4:7], s[0:1], 0x40
    dd 0xbfc70000    ; 000d4: s_wait_kmcnt 0x0
    dd 0xd6fe7c08, 0x0019ff04, 0x00002800    ; 000d8: v_mad_co_u64_u32 v[8:9], null, v4, 0x2800, s[6:7]
    dd 0x36040090    ; 000e4: v_and_b32_e32 v2, 16, v0
    dd 0xbf870091    ; 000e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040481    ; 000ec: v_lshlrev_b32_e32 v2, 1, v2
    dd 0x50100508    ; 000f0: v_add_nc_u64_e32 v[8:9], v[8:9], v[2:3]
    dd 0x380c0c02    ; 000f4: v_or_b32_e32 v6, s2, v6
    dd 0x8106c11c    ; 000f8: s_add_co_i32 s6, s28, -1
    dd 0xbf870481    ; 000fc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0x260c0c06    ; 00100: v_min_u32_e32 v6, s6, v6
    dd 0xbf870091    ; 00104: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0006, 0x0011ff06, 0x00002800    ; 00108: v_mad_nc_u64_u32 v[6:7], v6, 0x2800, s[4:5]
    dd 0x500c0506    ; 00114: v_add_nc_u64_e32 v[6:7], v[6:7], v[2:3]
    dd 0x160402ff, 0x00000280    ; 00118: v_mul_u32_u24_e32 v2, 0x280, v1
    dd 0xbf870091    ; 00120: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040481    ; 00124: v_lshlrev_b32_e32 v2, 1, v2
    dd 0x50700506    ; 00128: v_add_nc_u64_e32 v[56:57], v[6:7], v[2:3]
    dd 0x50040508    ; 0012c: v_add_nc_u64_e32 v[2:3], v[8:9], v[2:3]
    dd 0xbf881f9f    ; 00130: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c07c, 0x0000000a, 0x00001038    ; 00134: global_load_b128 v[10:13], v[56:57], off offset:16
    dd 0xbf880f9f    ; 00140: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000006, 0x00000038    ; 00144: global_load_b128 v[6:9], v[56:57], off
    dd 0xbf850001    ; 00150: s_clause 0x1
    dd 0xee05c07c, 0x00000012, 0x00001002    ; 00154: global_load_b128 v[18:21], v[2:3], off offset:16
    dd 0xee05c07c, 0x0000000e, 0x00000002    ; 00160: global_load_b128 v[14:17], v[2:3], off
    dd 0xbfc00000    ; 0016c: s_wait_loadcnt 0x0
    dd 0xcc620018, 0x1a021d06    ; 00170: v_wmma_f32_16x16x32_bf16 v[24:31], v[6:13], v[14:21], 0
    dd 0xbf880f9f    ; 00178: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0017c: s_clause 0x1
    dd 0xee05c07c, 0x00000012, 0x00005038    ; 00180: global_load_b128 v[18:21], v[56:57], off offset:80
    dd 0xee05c07c, 0x0000000e, 0x00004038    ; 0018c: global_load_b128 v[14:17], v[56:57], off offset:64
    dd 0xbf850001    ; 00198: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00005002    ; 0019c: global_load_b128 v[36:39], v[2:3], off offset:80
    dd 0xee05c07c, 0x00000020, 0x00004002    ; 001a8: global_load_b128 v[32:35], v[2:3], off offset:64
    dd 0xbfc00000    ; 001b4: s_wait_loadcnt 0x0
    dd 0xcc620006, 0x1a02410e    ; 001b8: v_wmma_f32_16x16x32_bf16 v[6:13], v[14:21], v[32:39], 0
    dd 0xbf880f9f    ; 001c0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 001c4: s_clause 0x1
    dd 0xee05c07c, 0x00000012, 0x00009038    ; 001c8: global_load_b128 v[18:21], v[56:57], off offset:144
    dd 0xee05c07c, 0x0000000e, 0x00008038    ; 001d4: global_load_b128 v[14:17], v[56:57], off offset:128
    dd 0xbf850001    ; 001e0: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00009002    ; 001e4: global_load_b128 v[36:39], v[2:3], off offset:144
    dd 0xee05c07c, 0x00000020, 0x00008002    ; 001f0: global_load_b128 v[32:35], v[2:3], off offset:128
    dd 0xbfc00000    ; 001fc: s_wait_loadcnt 0x0
    dd 0xcc620028, 0x1a02410e    ; 00200: v_wmma_f32_16x16x32_bf16 v[40:47], v[14:21], v[32:39], 0
    dd 0xbf880f9f    ; 00208: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0020c: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x0000d038    ; 00210: global_load_b128 v[36:39], v[56:57], off offset:208
    dd 0xee05c07c, 0x00000020, 0x0000c038    ; 0021c: global_load_b128 v[32:35], v[56:57], off offset:192
    dd 0xbf850001    ; 00228: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x0000d002    ; 0022c: global_load_b128 v[52:55], v[2:3], off offset:208
    dd 0xee05c07c, 0x00000030, 0x0000c002    ; 00238: global_load_b128 v[48:51], v[2:3], off offset:192
    dd 0xbfc00000    ; 00244: s_wait_loadcnt 0x0
    dd 0xcc620010, 0x1a026120    ; 00248: v_wmma_f32_16x16x32_bf16 v[16:23], v[32:39], v[48:55], 0
    dd 0xbf880f9f    ; 00250: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00254: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00011038    ; 00258: global_load_b128 v[36:39], v[56:57], off offset:272
    dd 0xee05c07c, 0x00000020, 0x00010038    ; 00264: global_load_b128 v[32:35], v[56:57], off offset:256
    dd 0xbf850001    ; 00270: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00011002    ; 00274: global_load_b128 v[52:55], v[2:3], off offset:272
    dd 0xee05c07c, 0x00000030, 0x00010002    ; 00280: global_load_b128 v[48:51], v[2:3], off offset:256
    dd 0xbfc00000    ; 0028c: s_wait_loadcnt 0x0
    dd 0xcc620018, 0x1c626120    ; 00290: v_wmma_f32_16x16x32_bf16 v[24:31], v[32:39], v[48:55], v[24:31]
    dd 0xbf880f9f    ; 00298: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0029c: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00015038    ; 002a0: global_load_b128 v[36:39], v[56:57], off offset:336
    dd 0xee05c07c, 0x00000020, 0x00014038    ; 002ac: global_load_b128 v[32:35], v[56:57], off offset:320
    dd 0xbf850001    ; 002b8: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00015002    ; 002bc: global_load_b128 v[52:55], v[2:3], off offset:336
    dd 0xee05c07c, 0x00000030, 0x00014002    ; 002c8: global_load_b128 v[48:51], v[2:3], off offset:320
    dd 0xbfc00000    ; 002d4: s_wait_loadcnt 0x0
    dd 0xcc620006, 0x1c1a6120    ; 002d8: v_wmma_f32_16x16x32_bf16 v[6:13], v[32:39], v[48:55], v[6:13]
    dd 0xbf880f9f    ; 002e0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 002e4: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00019038    ; 002e8: global_load_b128 v[36:39], v[56:57], off offset:400
    dd 0xee05c07c, 0x00000020, 0x00018038    ; 002f4: global_load_b128 v[32:35], v[56:57], off offset:384
    dd 0xbf850001    ; 00300: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00019002    ; 00304: global_load_b128 v[52:55], v[2:3], off offset:400
    dd 0xee05c07c, 0x00000030, 0x00018002    ; 00310: global_load_b128 v[48:51], v[2:3], off offset:384
    dd 0xbfc00000    ; 0031c: s_wait_loadcnt 0x0
    dd 0xcc620028, 0x1ca26120    ; 00320: v_wmma_f32_16x16x32_bf16 v[40:47], v[32:39], v[48:55], v[40:47]
    dd 0xbf880f9f    ; 00328: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0032c: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x0001d038    ; 00330: global_load_b128 v[36:39], v[56:57], off offset:464
    dd 0xee05c07c, 0x00000020, 0x0001c038    ; 0033c: global_load_b128 v[32:35], v[56:57], off offset:448
    dd 0xbf850001    ; 00348: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x0001d002    ; 0034c: global_load_b128 v[52:55], v[2:3], off offset:464
    dd 0xee05c07c, 0x00000030, 0x0001c002    ; 00358: global_load_b128 v[48:51], v[2:3], off offset:448
    dd 0xbfc00000    ; 00364: s_wait_loadcnt 0x0
    dd 0xcc620010, 0x1c426120    ; 00368: v_wmma_f32_16x16x32_bf16 v[16:23], v[32:39], v[48:55], v[16:23]
    dd 0xbf880f9f    ; 00370: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00374: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00021038    ; 00378: global_load_b128 v[36:39], v[56:57], off offset:528
    dd 0xee05c07c, 0x00000020, 0x00020038    ; 00384: global_load_b128 v[32:35], v[56:57], off offset:512
    dd 0xbf850001    ; 00390: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00021002    ; 00394: global_load_b128 v[52:55], v[2:3], off offset:528
    dd 0xee05c07c, 0x00000030, 0x00020002    ; 003a0: global_load_b128 v[48:51], v[2:3], off offset:512
    dd 0xbfc00000    ; 003ac: s_wait_loadcnt 0x0
    dd 0xcc620018, 0x1c626120    ; 003b0: v_wmma_f32_16x16x32_bf16 v[24:31], v[32:39], v[48:55], v[24:31]
    dd 0xbf880f9f    ; 003b8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 003bc: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00025038    ; 003c0: global_load_b128 v[36:39], v[56:57], off offset:592
    dd 0xee05c07c, 0x00000020, 0x00024038    ; 003cc: global_load_b128 v[32:35], v[56:57], off offset:576
    dd 0xbf850001    ; 003d8: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00025002    ; 003dc: global_load_b128 v[52:55], v[2:3], off offset:592
    dd 0xee05c07c, 0x00000030, 0x00024002    ; 003e8: global_load_b128 v[48:51], v[2:3], off offset:576
    dd 0xbfc00000    ; 003f4: s_wait_loadcnt 0x0
    dd 0xcc620006, 0x1c1a6120    ; 003f8: v_wmma_f32_16x16x32_bf16 v[6:13], v[32:39], v[48:55], v[6:13]
    dd 0xbf880f9f    ; 00400: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00404: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00029038    ; 00408: global_load_b128 v[36:39], v[56:57], off offset:656
    dd 0xee05c07c, 0x00000020, 0x00028038    ; 00414: global_load_b128 v[32:35], v[56:57], off offset:640
    dd 0xbf850001    ; 00420: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00029002    ; 00424: global_load_b128 v[52:55], v[2:3], off offset:656
    dd 0xee05c07c, 0x00000030, 0x00028002    ; 00430: global_load_b128 v[48:51], v[2:3], off offset:640
    dd 0xbfc00000    ; 0043c: s_wait_loadcnt 0x0
    dd 0xcc620028, 0x1ca26120    ; 00440: v_wmma_f32_16x16x32_bf16 v[40:47], v[32:39], v[48:55], v[40:47]
    dd 0xbf880f9f    ; 00448: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0044c: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x0002d038    ; 00450: global_load_b128 v[36:39], v[56:57], off offset:720
    dd 0xee05c07c, 0x00000020, 0x0002c038    ; 0045c: global_load_b128 v[32:35], v[56:57], off offset:704
    dd 0xbf850001    ; 00468: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x0002d002    ; 0046c: global_load_b128 v[52:55], v[2:3], off offset:720
    dd 0xee05c07c, 0x00000030, 0x0002c002    ; 00478: global_load_b128 v[48:51], v[2:3], off offset:704
    dd 0xbfc00000    ; 00484: s_wait_loadcnt 0x0
    dd 0xcc620010, 0x1c426120    ; 00488: v_wmma_f32_16x16x32_bf16 v[16:23], v[32:39], v[48:55], v[16:23]
    dd 0xbf880f9f    ; 00490: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00494: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00031038    ; 00498: global_load_b128 v[36:39], v[56:57], off offset:784
    dd 0xee05c07c, 0x00000020, 0x00030038    ; 004a4: global_load_b128 v[32:35], v[56:57], off offset:768
    dd 0xbf850001    ; 004b0: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00031002    ; 004b4: global_load_b128 v[52:55], v[2:3], off offset:784
    dd 0xee05c07c, 0x00000030, 0x00030002    ; 004c0: global_load_b128 v[48:51], v[2:3], off offset:768
    dd 0xbfc00000    ; 004cc: s_wait_loadcnt 0x0
    dd 0xcc620018, 0x1c626120    ; 004d0: v_wmma_f32_16x16x32_bf16 v[24:31], v[32:39], v[48:55], v[24:31]
    dd 0xbf880f9f    ; 004d8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 004dc: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00035038    ; 004e0: global_load_b128 v[36:39], v[56:57], off offset:848
    dd 0xee05c07c, 0x00000020, 0x00034038    ; 004ec: global_load_b128 v[32:35], v[56:57], off offset:832
    dd 0xbf850001    ; 004f8: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00035002    ; 004fc: global_load_b128 v[52:55], v[2:3], off offset:848
    dd 0xee05c07c, 0x00000030, 0x00034002    ; 00508: global_load_b128 v[48:51], v[2:3], off offset:832
    dd 0xbfc00000    ; 00514: s_wait_loadcnt 0x0
    dd 0xcc620006, 0x1c1a6120    ; 00518: v_wmma_f32_16x16x32_bf16 v[6:13], v[32:39], v[48:55], v[6:13]
    dd 0xbf880f9f    ; 00520: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00524: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00039038    ; 00528: global_load_b128 v[36:39], v[56:57], off offset:912
    dd 0xee05c07c, 0x00000020, 0x00038038    ; 00534: global_load_b128 v[32:35], v[56:57], off offset:896
    dd 0xbf850001    ; 00540: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00039002    ; 00544: global_load_b128 v[52:55], v[2:3], off offset:912
    dd 0xee05c07c, 0x00000030, 0x00038002    ; 00550: global_load_b128 v[48:51], v[2:3], off offset:896
    dd 0xbfc00000    ; 0055c: s_wait_loadcnt 0x0
    dd 0xcc620028, 0x1ca26120    ; 00560: v_wmma_f32_16x16x32_bf16 v[40:47], v[32:39], v[48:55], v[40:47]
    dd 0xbf880f9f    ; 00568: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0056c: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x0003d038    ; 00570: global_load_b128 v[36:39], v[56:57], off offset:976
    dd 0xee05c07c, 0x00000020, 0x0003c038    ; 0057c: global_load_b128 v[32:35], v[56:57], off offset:960
    dd 0xbf850001    ; 00588: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x0003d002    ; 0058c: global_load_b128 v[52:55], v[2:3], off offset:976
    dd 0xee05c07c, 0x00000030, 0x0003c002    ; 00598: global_load_b128 v[48:51], v[2:3], off offset:960
    dd 0xbfc00000    ; 005a4: s_wait_loadcnt 0x0
    dd 0xcc620010, 0x1c426120    ; 005a8: v_wmma_f32_16x16x32_bf16 v[16:23], v[32:39], v[48:55], v[16:23]
    dd 0xbf880f9f    ; 005b0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 005b4: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00041038    ; 005b8: global_load_b128 v[36:39], v[56:57], off offset:1040
    dd 0xee05c07c, 0x00000020, 0x00040038    ; 005c4: global_load_b128 v[32:35], v[56:57], off offset:1024
    dd 0xbf850001    ; 005d0: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00041002    ; 005d4: global_load_b128 v[52:55], v[2:3], off offset:1040
    dd 0xee05c07c, 0x00000030, 0x00040002    ; 005e0: global_load_b128 v[48:51], v[2:3], off offset:1024
    dd 0xbfc00000    ; 005ec: s_wait_loadcnt 0x0
    dd 0xcc620018, 0x1c626120    ; 005f0: v_wmma_f32_16x16x32_bf16 v[24:31], v[32:39], v[48:55], v[24:31]
    dd 0xbf880f9f    ; 005f8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 005fc: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00045038    ; 00600: global_load_b128 v[36:39], v[56:57], off offset:1104
    dd 0xee05c07c, 0x00000020, 0x00044038    ; 0060c: global_load_b128 v[32:35], v[56:57], off offset:1088
    dd 0xbf850001    ; 00618: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00045002    ; 0061c: global_load_b128 v[52:55], v[2:3], off offset:1104
    dd 0xee05c07c, 0x00000030, 0x00044002    ; 00628: global_load_b128 v[48:51], v[2:3], off offset:1088
    dd 0xbfc00000    ; 00634: s_wait_loadcnt 0x0
    dd 0xcc620006, 0x1c1a6120    ; 00638: v_wmma_f32_16x16x32_bf16 v[6:13], v[32:39], v[48:55], v[6:13]
    dd 0xbf880f9f    ; 00640: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00644: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x00049038    ; 00648: global_load_b128 v[36:39], v[56:57], off offset:1168
    dd 0xee05c07c, 0x00000020, 0x00048038    ; 00654: global_load_b128 v[32:35], v[56:57], off offset:1152
    dd 0xbf850001    ; 00660: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x00049002    ; 00664: global_load_b128 v[52:55], v[2:3], off offset:1168
    dd 0xee05c07c, 0x00000030, 0x00048002    ; 00670: global_load_b128 v[48:51], v[2:3], off offset:1152
    dd 0xbfc00000    ; 0067c: s_wait_loadcnt 0x0
    dd 0xcc620028, 0x1ca26120    ; 00680: v_wmma_f32_16x16x32_bf16 v[40:47], v[32:39], v[48:55], v[40:47]
    dd 0xbf880f9f    ; 00688: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0068c: s_clause 0x1
    dd 0xee05c07c, 0x00000024, 0x0004d038    ; 00690: global_load_b128 v[36:39], v[56:57], off offset:1232
    dd 0xee05c07c, 0x00000020, 0x0004c038    ; 0069c: global_load_b128 v[32:35], v[56:57], off offset:1216
    dd 0xbf850001    ; 006a8: s_clause 0x1
    dd 0xee05c07c, 0x00000034, 0x0004d002    ; 006ac: global_load_b128 v[52:55], v[2:3], off offset:1232
    dd 0xee05c07c, 0x00000030, 0x0004c002    ; 006b8: global_load_b128 v[48:51], v[2:3], off offset:1216
    dd 0xbfc00000    ; 006c4: s_wait_loadcnt 0x0
    dd 0xcc620010, 0x1c426120    ; 006c8: v_wmma_f32_16x16x32_bf16 v[16:23], v[32:39], v[48:55], v[16:23]
    dd 0xbf88ff83    ; 006d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6560002, 0x04151901    ; 006d4: v_lshl_or_b32 v2, v1, 12, v5
    dd 0x7e000000    ; 006dc: v_nop
    dd 0x7e000000    ; 006e0: v_nop
    dd 0x7e000000    ; 006e4: v_nop
    dd 0xca100118, 0x20200106    ; 006e8: v_dual_mov_b32 v32, v24 :: v_dual_mov_b32 v33, v6
    dd 0xbf870005    ; 006f0: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xca100128, 0x22220110    ; 006f4: v_dual_mov_b32 v34, v40 :: v_dual_mov_b32 v35, v16
    dd 0xbf880f9f    ; 006fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00002002    ; 00700: ds_store_b128 v2, v[32:35]
    dd 0xca100119, 0x0e0e0107    ; 00708: v_dual_mov_b32 v14, v25 :: v_dual_mov_b32 v15, v7
    dd 0x7e200329    ; 00710: v_mov_b32_e32 v16, v41
    dd 0xbf880f9f    ; 00714: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0200, 0x00000e02    ; 00718: ds_store_b128 v2, v[14:17] offset:512
    dd 0xbf88ff83    ; 00720: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca10011a, 0x0e0e0108    ; 00724: v_dual_mov_b32 v14, v26 :: v_dual_mov_b32 v15, v8
    dd 0xca10012a, 0x10100112    ; 0072c: v_dual_mov_b32 v16, v42 :: v_dual_mov_b32 v17, v18
    dd 0xbf880f9f    ; 00734: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0400, 0x00000e02    ; 00738: ds_store_b128 v2, v[14:17] offset:1024
    dd 0xbf88ff83    ; 00740: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca10011b, 0x10100109    ; 00744: v_dual_mov_b32 v16, v27 :: v_dual_mov_b32 v17, v9
    dd 0x7e24032b    ; 0074c: v_mov_b32_e32 v18, v43
    dd 0xbf880f9f    ; 00750: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0600, 0x00001002    ; 00754: ds_store_b128 v2, v[16:19] offset:1536
    dd 0xca10011c, 0x0606010a    ; 0075c: v_dual_mov_b32 v6, v28 :: v_dual_mov_b32 v7, v10
    dd 0xca10012c, 0x08080114    ; 00764: v_dual_mov_b32 v8, v44 :: v_dual_mov_b32 v9, v20
    dd 0xbf880f9f    ; 0076c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0800, 0x00000602    ; 00770: ds_store_b128 v2, v[6:9] offset:2048
    dd 0xbf88ff87    ; 00778: s_wait_alu depctr_vm_vsrc(1)
    dd 0xca10011d, 0x1212010b    ; 0077c: v_dual_mov_b32 v18, v29 :: v_dual_mov_b32 v19, v11
    dd 0x7e28032d    ; 00784: v_mov_b32_e32 v20, v45
    dd 0xbf880f9f    ; 00788: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0a00, 0x00001202    ; 0078c: ds_store_b128 v2, v[18:21] offset:2560
    dd 0xbf88ff87    ; 00794: s_wait_alu depctr_vm_vsrc(1)
    dd 0xca10011e, 0x0606010c    ; 00798: v_dual_mov_b32 v6, v30 :: v_dual_mov_b32 v7, v12
    dd 0xca10012e, 0x08080116    ; 007a0: v_dual_mov_b32 v8, v46 :: v_dual_mov_b32 v9, v22
    dd 0xbf880f9f    ; 007a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0c00, 0x00000602    ; 007ac: ds_store_b128 v2, v[6:9] offset:3072
    dd 0xcf20811f, 0x0000012f, 0x0e00000c    ; 007b4: v_dual_mov_b32 v12, v31 :: v_dual_mov_b32 v14, v47
    dd 0x7e1e0317    ; 007c0: v_mov_b32_e32 v15, v23
    dd 0xbf880f9f    ; 007c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0e00, 0x00000c02    ; 007c8: ds_store_b128 v2, v[12:15] offset:3584
    dd 0x8c7e037e    ; 007d0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc60000    ; 007d4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 007d8: s_barrier_signal -1
    dd 0xbf94ffff    ; 007dc: s_barrier_wait 0xffff
    dd 0xbe83206a    ; 007e0: s_and_saveexec_b32 s3, vcc_lo
    dd 0xbfa50808    ; 007e4: s_cbranch_execz 2056
    dd 0x32000081    ; 007e8: v_lshrrev_b32_e32 v0, 1, v0
    dd 0xbf870091    ; 007ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36000088    ; 007f0: v_and_b32_e32 v0, 8, v0
    dd 0xd6580000, 0x04060002    ; 007f4: v_or3_b32 v0, s2, v0, v1
    dd 0xbf870001    ; 007fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c98001c    ; 00800: v_cmp_gt_u32_e32 vcc_lo, s28, v0
    dd 0x8b7e6a7e    ; 00804: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa507ff    ; 00808: s_cbranch_execz 2047
    dd 0xd656001e, 0x04151301    ; 0080c: v_lshl_or_b32 v30, v1, 9, v5
    dd 0x7e020280    ; 00814: v_mov_b32_e32 v1, 0
    dd 0xf4002000, 0xf8000050    ; 00818: s_load_b64 s[0:1], s[0:1], 0x50
    dd 0xbe8200ff, 0x3c800000    ; 00820: s_mov_b32 s2, 0x3c800000
    dd 0xbf881f87    ; 00828: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(1)
    dd 0xdbfc0000, 0x0600001e    ; 0082c: ds_load_b128 v[6:9], v30
    dd 0x3e440087    ; 00834: v_lshlrev_b64_e32 v[34:35], 7, v[0:1]
    dd 0x30000882    ; 00838: v_lshlrev_b32_e32 v0, 2, v4
    dd 0xbf880f87    ; 0083c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xdbfc1000, 0x0200001e    ; 00840: ds_load_b128 v[2:5], v30 offset:4096
    dd 0xdbfc2000, 0x0a00001e    ; 00848: ds_load_b128 v[10:13], v30 offset:8192
    dd 0xdbfc3000, 0x0e00001e    ; 00850: ds_load_b128 v[14:17], v30 offset:12288
    dd 0xdbfc4000, 0x1200001e    ; 00858: ds_load_b128 v[18:21], v30 offset:16384
    dd 0xdbfc5000, 0x1600001e    ; 00860: ds_load_b128 v[22:25], v30 offset:20480
    dd 0xdbfc6000, 0x1a00001e    ; 00868: ds_load_b128 v[26:29], v30 offset:24576
    dd 0xbf88ff83    ; 00870: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc7000, 0x1e00001e    ; 00874: ds_load_b128 v[30:33], v30 offset:28672
    dd 0xbfc70000    ; 0087c: s_wait_kmcnt 0x0
    dd 0x50444400    ; 00880: v_add_nc_u64_e32 v[34:35], s[0:1], v[34:35]
    dd 0xbfc60007    ; 00884: s_wait_dscnt 0x7
    dd 0xcc294008, 0x0a010108    ; 00888: v_pk_add_f32 v[8:9], v[8:9], 0 op_sel_hi:[1,0]
    dd 0xcc294006, 0x0a010106    ; 00890: v_pk_add_f32 v[6:7], v[6:7], 0 op_sel_hi:[1,0]
    dd 0xbf8701a3    ; 00898: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x50000122    ; 0089c: v_add_nc_u64_e32 v[0:1], v[34:35], v[0:1]
    dd 0xbfc60006    ; 008a0: s_wait_dscnt 0x6
    dd 0xcc294004, 0x1a020908    ; 008a4: v_pk_add_f32 v[4:5], v[8:9], v[4:5]
    dd 0xbf870123    ; 008ac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a020506    ; 008b0: v_pk_add_f32 v[2:3], v[6:7], v[2:3]
    dd 0xbfc60005    ; 008b8: s_wait_dscnt 0x5
    dd 0xcc294004, 0x1a021904    ; 008bc: v_pk_add_f32 v[4:5], v[4:5], v[12:13]
    dd 0xbf870122    ; 008c4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021502    ; 008c8: v_pk_add_f32 v[2:3], v[2:3], v[10:11]
    dd 0xbfc60004    ; 008d0: s_wait_dscnt 0x4
    dd 0xcc294004, 0x1a022104    ; 008d4: v_pk_add_f32 v[4:5], v[4:5], v[16:17]
    dd 0xbf870122    ; 008dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a021d02    ; 008e0: v_pk_add_f32 v[2:3], v[2:3], v[14:15]
    dd 0xbfc60003    ; 008e8: s_wait_dscnt 0x3
    dd 0xcc294004, 0x1a022904    ; 008ec: v_pk_add_f32 v[4:5], v[4:5], v[20:21]
    dd 0xbf870122    ; 008f4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a022502    ; 008f8: v_pk_add_f32 v[2:3], v[2:3], v[18:19]
    dd 0xbfc60002    ; 00900: s_wait_dscnt 0x2
    dd 0xcc294004, 0x1a023104    ; 00904: v_pk_add_f32 v[4:5], v[4:5], v[24:25]
    dd 0xbf870122    ; 0090c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a022d02    ; 00910: v_pk_add_f32 v[2:3], v[2:3], v[22:23]
    dd 0xbfc60001    ; 00918: s_wait_dscnt 0x1
    dd 0xcc294004, 0x1a023904    ; 0091c: v_pk_add_f32 v[4:5], v[4:5], v[28:29]
    dd 0xbf870122    ; 00924: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc294002, 0x1a023502    ; 00928: v_pk_add_f32 v[2:3], v[2:3], v[26:27]
    dd 0xbfc60000    ; 00930: s_wait_dscnt 0x0
    dd 0xcc294004, 0x1a024104    ; 00934: v_pk_add_f32 v[4:5], v[4:5], v[32:33]
    dd 0xbf870092    ; 0093c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc294002, 0x1a023d02    ; 00940: v_pk_add_f32 v[2:3], v[2:3], v[30:31]
    dd 0xcf104104, 0x00050102, 0x02000304    ; 00948: v_dual_add_f32 v4, v4, v5 :: v_dual_add_f32 v2, v2, v3
    dd 0xbf870091    ; 00954: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040902    ; 00958: v_add_f32_e32 v2, v2, v4
    dd 0xd6100003, 0x02052102    ; 0095c: v_bfe_u32 v3, v2, 16, 1
    dd 0xbf870091    ; 00964: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550002, 0x03fe0702, 0x00007fff    ; 00968: v_add3_u32 v2, v2, v3, 0x7fff
    dd 0xcc3d0802, 0x8a000502    ; 00974: v_fma_mix_f32_bf16 v2, v2, s2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf880f9f    ; 0097c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000000    ; 00980: global_store_b32 v[0:1], v2, off
    dd 0xbfb60003    ; 0098c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 00990: s_endpgm
    dd 0xbf850002    ; 00994: s_clause 0x2
    dd 0xf4006400, 0xf8000000    ; 00998: s_load_b256 s[16:23], s[0:1], 0x0
    dd 0xf4004200, 0xf8000020    ; 009a0: s_load_b128 s[8:11], s[0:1], 0x20
    dd 0xf4002300, 0xf8000030    ; 009a8: s_load_b64 s[12:13], s[0:1], 0x30
    dd 0x36080083    ; 009b0: v_and_b32_e32 v4, 3, v0
    dd 0xbfc50000    ; 009b4: s_wait_xcnt 0x0
    dd 0xbe8000ff, 0x000000e0    ; 009b8: s_mov_b32 s0, 0xe0
    dd 0xbf8701c9    ; 009c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xcf452084, 0x00020000, 0x0540004a    ; 009c4: v_dual_lshlrev_b32 v74, 4, v2 :: v_dual_bitop2_b32 v5, s0, v0 bitop3:0x40
    dd 0xca220080, 0x4d060287    ; 009d0: v_dual_mov_b32 v77, 0 :: v_dual_lshlrev_b32 v6, 7, v1
    dd 0xcf451082, 0x00020084, 0x07000003    ; 009d8: v_dual_lshlrev_b32 v3, 2, v2 :: v_dual_lshlrev_b32 v7, 4, v0
    dd 0xcf451089, 0x00010089, 0x04000408    ; 009e4: v_dual_lshlrev_b32 v8, 9, v1 :: v_dual_lshlrev_b32 v4, 9, v4
    dd 0x360c0cff, 0x00000180    ; 009f0: v_and_b32_e32 v6, 0x180, v6
    dd 0xbe8000ff, 0x00000070    ; 009f8: s_mov_b32 s0, 0x70
    dd 0xbf870483    ; 00a00: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452084, 0x00050000, 0x0940034c    ; 00a04: v_dual_lshlrev_b32 v76, 4, v5 :: v_dual_bitop2_b32 v9, s0, v3 bitop3:0x40
    dd 0xbf870003    ; 00a10: s_delay_alu instid0(VALU_DEP_3)
    dd 0x380a10ff, 0x00001000    ; 00a14: v_or_b32_e32 v5, 0x1000, v8
    dd 0x381410ff, 0x00002000    ; 00a1c: v_or_b32_e32 v10, 0x2000, v8
    dd 0x381610ff, 0x00003000    ; 00a24: v_or_b32_e32 v11, 0x3000, v8
    dd 0x381810ff, 0x00005000    ; 00a2c: v_or_b32_e32 v12, 0x5000, v8
    dd 0x381a10ff, 0x00006000    ; 00a34: v_or_b32_e32 v13, 0x6000, v8
    dd 0x381c10ff, 0x00007000    ; 00a3c: v_or_b32_e32 v14, 0x7000, v8
    dd 0x8b0eff1d, 0x0000007f    ; 00a44: s_and_b32 s14, s29, 0x7f
    dd 0x381010ff, 0x00009000    ; 00a4c: v_or_b32_e32 v8, 0x9000, v8
    dd 0xbe990080    ; 00a54: s_mov_b32 s25, 0
    dd 0xd6580004, 0x04260d04    ; 00a58: v_or3_b32 v4, v4, v6, v9
    dd 0x850f871d    ; 00a60: s_lshr_b32 s15, s29, 7
    dd 0x811e8f1c    ; 00a64: s_add_co_i32 s30, s28, 15
    dd 0x9618ff0e, 0x0000a000    ; 00a68: s_mul_i32 s24, s14, 0xa000
    dd 0x961fa80e    ; 00a70: s_mul_i32 s31, s14, 40
    dd 0xd657002e, 0x0411ff07, 0x00000800    ; 00a74: v_and_or_b32 v46, v7, 0x800, v4
    dd 0xbfc70000    ; 00a80: s_wait_kmcnt 0x0
    dd 0xbf850001    ; 00a84: s_clause 0x1
    dd 0xf400600b, 0x3e000000    ; 00a88: s_load_b256 s[0:7], s[22:23], s31 offset:0x0
    dd 0xf400268b, 0x3e000020    ; 00a90: s_load_b64 s[26:27], s[22:23], s31 offset:0x20
    dd 0xd657002f, 0x0411ff05, 0x00001800    ; 00a98: v_and_or_b32 v47, v5, 0x1800, v4
    dd 0xd6570030, 0x0411ff0b, 0x00003800    ; 00aa4: v_and_or_b32 v48, v11, 0x3800, v4
    dd 0xd6570031, 0x0411ff0c, 0x00005800    ; 00ab0: v_and_or_b32 v49, v12, 0x5800, v4
    dd 0xbfc50000    ; 00abc: s_wait_xcnt 0x0
    dd 0x8516841e    ; 00ac0: s_lshr_b32 s22, s30, 4
    dd 0xd6570032, 0x0411ff0d, 0x00006800    ; 00ac4: v_and_or_b32 v50, v13, 0x6800, v4
    dd 0x81178216    ; 00ad0: s_add_co_i32 s23, s22, 2
    dd 0xd6570033, 0x0411ff08, 0x00009800    ; 00ad4: v_and_or_b32 v51, v8, 0x9800, v4
    dd 0x9697ff17, 0x55555556    ; 00ae0: s_mul_hi_u32 s23, s23, 0x55555556
    dd 0xd6570034, 0x0411ff0a, 0x00002800    ; 00ae8: v_and_or_b32 v52, v10, 0x2800, v4
    dd 0x960f0f17    ; 00af4: s_mul_i32 s15, s23, s15
    dd 0xd6570035, 0x0411ff0e, 0x00007800    ; 00af8: v_and_or_b32 v53, v14, 0x7800, v4
    dd 0x8117170f    ; 00b04: s_add_co_i32 s23, s15, s23
    dd 0x4ab4020f    ; 00b08: v_add_nc_u32_e32 v90, s15, v1
    dd 0x89961617    ; 00b0c: s_min_u32 s22, s23, s22
    dd 0xa9941814    ; 00b10: s_add_nc_u64 s[20:21], s[20:21], s[24:25]
    dd 0x7e96034d    ; 00b14: v_mov_b32_e32 v75, v77
    dd 0xbf870112    ; 00b18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c98b416    ; 00b1c: v_cmp_gt_u32_e32 vcc_lo, s22, v90
    dd 0x50089414    ; 00b20: v_add_nc_u64_e32 v[4:5], s[20:21], v[74:75]
    dd 0xbf870001    ; 00b24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50589904    ; 00b28: v_add_nc_u64_e32 v[44:45], v[4:5], v[76:77]
    dd 0xbf880f9f    ; 00b2c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850009    ; 00b30: s_clause 0x9
    dd 0xee05c07c, 0x00100004, 0x0000002c    ; 00b34: global_load_b128 v[4:7], v[44:45], off th:TH_LOAD_NT
    dd 0xee05c07c, 0x00100008, 0x0010002c    ; 00b40: global_load_b128 v[8:11], v[44:45], off offset:4096 th:TH_LOAD_NT
    dd 0xee05c07c, 0x0010000c, 0x0020002c    ; 00b4c: global_load_b128 v[12:15], v[44:45], off offset:8192 th:TH_LOAD_NT
    dd 0xee05c07c, 0x00100010, 0x0030002c    ; 00b58: global_load_b128 v[16:19], v[44:45], off offset:12288 th:TH_LOAD_NT
    dd 0xee05c07c, 0x00100014, 0x0040002c    ; 00b64: global_load_b128 v[20:23], v[44:45], off offset:16384 th:TH_LOAD_NT
    dd 0xee05c07c, 0x00100018, 0x0050002c    ; 00b70: global_load_b128 v[24:27], v[44:45], off offset:20480 th:TH_LOAD_NT
    dd 0xee05c07c, 0x0010001c, 0x0060002c    ; 00b7c: global_load_b128 v[28:31], v[44:45], off offset:24576 th:TH_LOAD_NT
    dd 0xee05c07c, 0x00100020, 0x0070002c    ; 00b88: global_load_b128 v[32:35], v[44:45], off offset:28672 th:TH_LOAD_NT
    dd 0xee05c07c, 0x00100024, 0x0080002c    ; 00b94: global_load_b128 v[36:39], v[44:45], off offset:32768 th:TH_LOAD_NT
    dd 0xee05c07c, 0x00100028, 0x0090002c    ; 00ba0: global_load_b128 v[40:43], v[44:45], off offset:36864 th:TH_LOAD_NT
    dd 0xbfc00009    ; 00bac: s_wait_loadcnt 0x9
    dd 0xdb7c0000, 0x0000042e    ; 00bb0: ds_store_b128 v46, v[4:7]
    dd 0xbfc00008    ; 00bb8: s_wait_loadcnt 0x8
    dd 0xdb7c0000, 0x0000082f    ; 00bbc: ds_store_b128 v47, v[8:11]
    dd 0xbfc00007    ; 00bc4: s_wait_loadcnt 0x7
    dd 0xdb7c0000, 0x00000c34    ; 00bc8: ds_store_b128 v52, v[12:15]
    dd 0xbfc00006    ; 00bd0: s_wait_loadcnt 0x6
    dd 0xdb7c0000, 0x00001030    ; 00bd4: ds_store_b128 v48, v[16:19]
    dd 0xbfc00005    ; 00bdc: s_wait_loadcnt 0x5
    dd 0xdb7c4000, 0x0000142e    ; 00be0: ds_store_b128 v46, v[20:23] offset:16384
    dd 0xbfc00004    ; 00be8: s_wait_loadcnt 0x4
    dd 0xdb7c0000, 0x00001831    ; 00bec: ds_store_b128 v49, v[24:27]
    dd 0xbfc00003    ; 00bf4: s_wait_loadcnt 0x3
    dd 0xdb7c0000, 0x00001c32    ; 00bf8: ds_store_b128 v50, v[28:31]
    dd 0xbfc00002    ; 00c00: s_wait_loadcnt 0x2
    dd 0xdb7c0000, 0x00002035    ; 00c04: ds_store_b128 v53, v[32:35]
    dd 0xbfc00001    ; 00c0c: s_wait_loadcnt 0x1
    dd 0xdb7c8000, 0x0000242e    ; 00c10: ds_store_b128 v46, v[36:39] offset:32768
    dd 0xbfc00000    ; 00c18: s_wait_loadcnt 0x0
    dd 0xdb7c0000, 0x00002833    ; 00c1c: ds_store_b128 v51, v[40:43]
    dd 0xbfc60000    ; 00c24: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00c28: s_barrier_signal -1
    dd 0xbf94ffff    ; 00c2c: s_barrier_wait 0xffff
    dd 0xbe8f206a    ; 00c30: s_and_saveexec_b32 s15, vcc_lo
    dd 0xbfa506f4    ; 00c34: s_cbranch_execz 1780
    dd 0xbe8f0019    ; 00c38: s_mov_b32 s15, s25
    dd 0xbfc70000    ; 00c3c: s_wait_kmcnt 0x0
    dd 0xca100000, 0x4040001a    ; 00c40: v_dual_mov_b32 v64, s0 :: v_dual_mov_b32 v65, s26
    dd 0xcf212001, 0x0000008f, 0x01400042    ; 00c48: v_dual_mov_b32 v66, s1 :: v_dual_bitop2_b32 v1, 15, v0 bitop3:0x40
    dd 0x32040484    ; 00c54: v_lshrrev_b32_e32 v2, 4, v2
    dd 0x8114c11c    ; 00c58: s_add_co_i32 s20, s28, -1
    dd 0xcf21201b, 0x00000090, 0x4c400043    ; 00c5c: v_dual_mov_b32 v67, s27 :: v_dual_bitop2_b32 v76, 16, v0 bitop3:0x40
    dd 0xbf0c811d    ; 00c68: s_bitcmp0_b32 s29, 1
    dd 0xcf212002, 0x000000c0, 0x4b140344    ; 00c6c: v_dual_mov_b32 v68, s2 :: v_dual_bitop2_b32 v75, 64, v3 bitop3:0x14
    dd 0xa9800e0c    ; 00c78: s_add_nc_u64 s[0:1], s[12:13], s[14:15]
    dd 0xbf870002    ; 00c7c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x509c9810    ; 00c80: v_add_nc_u64_e32 v[78:79], s[16:17], v[76:77]
    dd 0xca220003, 0x454c0485    ; 00c84: v_dual_mov_b32 v69, s3 :: v_dual_lshlrev_b32 v76, 5, v2
    dd 0x981080c1    ; 00c8c: s_cselect_b32 s16, -1, 0
    dd 0xbf88ff83    ; 00c90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf211004, 0x00000082, 0x04000246    ; 00c94: v_dual_mov_b32 v70, s4 :: v_dual_lshlrev_b32 v4, 2, v2
    dd 0x8402871d    ; 00ca0: s_lshl_b32 s2, s29, 7
    dd 0x7e8e0205    ; 00ca4: v_mov_b32_e32 v71, s5
    dd 0x7c940480    ; 00ca8: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0x8404840e    ; 00cac: s_lshl_b32 s4, s14, 4
    dd 0x7e900206    ; 00cb0: v_mov_b32_e32 v72, s6
    dd 0x8b18ff02, 0x00000080    ; 00cb4: s_and_b32 s24, s2, 0x80
    dd 0x7e920207    ; 00cbc: v_mov_b32_e32 v73, s7
    dd 0xa9821808    ; 00cc0: s_add_nc_u64 s[2:3], s[8:9], s[24:25]
    dd 0xbf8700a9    ; 00cc4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x50a09802    ; 00cc8: v_add_nc_u64_e32 v[80:81], s[2:3], v[76:77]
    dd 0xd656004c, 0x0405095a    ; 00ccc: v_lshl_or_b32 v76, v90, 4, v1
    dd 0x3e00988b    ; 00cd4: v_lshlrev_b64_e32 v[0:1], 11, v[76:77]
    dd 0x3e049887    ; 00cd8: v_lshlrev_b64_e32 v[2:3], 7, v[76:77]
    dd 0x7eb6034c    ; 00cdc: v_mov_b32_e32 v91, v76
    dd 0xbf870193    ; 00ce0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6580000, 0x04100900    ; 00ce4: v_or3_b32 v0, v0, s4, v4
    dd 0x50a40400    ; 00cec: v_add_nc_u64_e32 v[82:83], s[0:1], v[2:3]
    dd 0xbf870092    ; 00cf0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5000000a    ; 00cf4: v_add_nc_u64_e32 v[0:1], s[10:11], v[0:1]
    dd 0x50a80088    ; 00cf8: v_add_nc_u64_e32 v[84:85], 8, v[0:1]
    dd 0xbfa00012    ; 00cfc: s_branch 18
    dd 0x8c7e117e    ; 00d00: s_or_b32 exec_lo, exec_lo, s17
    dd 0xbf88ff83    ; 00d04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50a8a8ff, 0x00040000    ; 00d08: v_add_nc_u64_e32 v[84:85], 0x40000, v[84:85]
    dd 0x50a4a4ff, 0x00004000    ; 00d10: v_add_nc_u64_e32 v[82:83], 0x4000, v[82:83]
    dd 0xbe8000ff, 0x00000080    ; 00d18: s_mov_b32 s0, 0x80
    dd 0xbf870099    ; 00d20: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410088, 0x005a0000, 0x5b005b5a    ; 00d24: v_dual_add_nc_u32 v90, 8, v90 :: v_dual_add_nc_u32 v91, s0, v91
    dd 0xd44b0000, 0x0202b416    ; 00d30: v_cmp_le_u32_e64 s0, s22, v90
    dd 0x8c191900    ; 00d38: s_or_b32 s25, s0, s25
    dd 0xbf870009    ; 00d3c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e197e    ; 00d40: s_and_not1_b32 exec_lo, exec_lo, s25
    dd 0xbfa506b0    ; 00d44: s_cbranch_execz 1712
    dd 0x2698b614    ; 00d48: v_min_u32_e32 v76, s20, v91
    dd 0xca100140, 0x6c6c0141    ; 00d4c: v_dual_mov_b32 v108, v64 :: v_dual_mov_b32 v109, v65
    dd 0xca100142, 0x6e6e0143    ; 00d54: v_dual_mov_b32 v110, v66 :: v_dual_mov_b32 v111, v67
    dd 0xbf870003    ; 00d5c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6fa0056, 0x0539ff4c, 0x00000500    ; 00d60: v_mad_nc_u64_u32 v[86:87], v76, 0x500, v[78:79]
    dd 0xd6fa0058, 0x0049514c    ; 00d6c: v_mad_nc_u64_u32 v[88:89], v76, 40, s[18:19]
    dd 0xca100144, 0x70700145    ; 00d74: v_dual_mov_b32 v112, v68 :: v_dual_mov_b32 v113, v69
    dd 0xca100146, 0x72720147    ; 00d7c: v_dual_mov_b32 v114, v70 :: v_dual_mov_b32 v115, v71
    dd 0x7ee80348    ; 00d84: v_mov_b32_e32 v116, v72
    dd 0x8b007e10    ; 00d88: s_and_b32 s0, s16, exec_lo
    dd 0xbf884f9f    ; 00d8c: s_wait_alu depctr_va_vdst(4)
    dd 0xbfc60000    ; 00d90: s_wait_dscnt 0x0
    dd 0xbf850003    ; 00d94: s_clause 0x3
    dd 0xee05c07c, 0x00000000, 0x00000056    ; 00d98: global_load_b128 v[0:3], v[86:87], off
    dd 0xee05c07c, 0x00000004, 0x00002056    ; 00da4: global_load_b128 v[4:7], v[86:87], off offset:32
    dd 0xee05c07c, 0x00000008, 0x00004056    ; 00db0: global_load_b128 v[8:11], v[86:87], off offset:64
    dd 0xee05c07c, 0x0000000c, 0x00006056    ; 00dbc: global_load_b128 v[12:15], v[86:87], off offset:96
    dd 0xbf883f9f    ; 00dc8: s_wait_alu depctr_va_vdst(3)
    dd 0xee05007c, 0x00000075, 0x00000058    ; 00dcc: global_load_b32 v117, v[88:89], off
    dd 0x7eec0349    ; 00dd8: v_mov_b32_e32 v118, v73
    dd 0xbfc00000    ; 00ddc: s_wait_loadcnt 0x0
    dd 0xbf850003    ; 00de0: s_clause 0x3
    dd 0xee05c07c, 0x00000010, 0x00040056    ; 00de4: global_load_b128 v[16:19], v[86:87], off offset:1024
    dd 0xee05c07c, 0x00000014, 0x00042056    ; 00df0: global_load_b128 v[20:23], v[86:87], off offset:1056
    dd 0xee05c07c, 0x00000018, 0x00044056    ; 00dfc: global_load_b128 v[24:27], v[86:87], off offset:1088
    dd 0xee05c07c, 0x0000001c, 0x00046056    ; 00e08: global_load_b128 v[28:31], v[86:87], off offset:1120
    dd 0xee05007c, 0x00000077, 0x00002058    ; 00e14: global_load_b32 v119, v[88:89], off offset:32
    dd 0xdbfc0600, 0x2c00004a    ; 00e20: ds_load_b128 v[44:47], v74 offset:1536
    dd 0xdbfc0400, 0x2800004a    ; 00e28: ds_load_b128 v[40:43], v74 offset:1024
    dd 0xdbfc0200, 0x2400004a    ; 00e30: ds_load_b128 v[36:39], v74 offset:512
    dd 0xdbfc0000, 0x2000004a    ; 00e38: ds_load_b128 v[32:35], v74
    dd 0xdbfc5000, 0x3000004a    ; 00e40: ds_load_b128 v[48:51], v74 offset:20480
    dd 0xdbfc5200, 0x3400004a    ; 00e48: ds_load_b128 v[52:55], v74 offset:20992
    dd 0xdbfc5600, 0x3c00004a    ; 00e50: ds_load_b128 v[60:63], v74 offset:22016
    dd 0xdbfc5400, 0x3800004a    ; 00e58: ds_load_b128 v[56:59], v74 offset:21504
    dd 0xbfc60004    ; 00e60: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202eb6c, 0xcc33005c, 0x02020120    ; 00e64: v_wmma_scale_f32_16x16x128_f8f6f4 v[92:99], v[32:47], v[0:15], 0, v108, v117
    dd 0xbfc60000    ; 00e74: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202eb6c, 0xcc330064, 0x02020130    ; 00e78: v_wmma_scale_f32_16x16x128_f8f6f4 v[100:107], v[48:63], v[0:15], 0, v108, v117
    dd 0xbfc00000    ; 00e88: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 00e8c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 00e90: s_clause 0x3
    dd 0xee05c07c, 0x00000000, 0x00008056    ; 00e94: global_load_b128 v[0:3], v[86:87], off offset:128
    dd 0xee05c07c, 0x00000004, 0x0000a056    ; 00ea0: global_load_b128 v[4:7], v[86:87], off offset:160
    dd 0xee05c07c, 0x00000008, 0x0000c056    ; 00eac: global_load_b128 v[8:11], v[86:87], off offset:192
    dd 0xee05c07c, 0x0000000c, 0x0000e056    ; 00eb8: global_load_b128 v[12:15], v[86:87], off offset:224
    dd 0xee05007c, 0x0000006c, 0x00000458    ; 00ec4: global_load_b32 v108, v[88:89], off offset:4
    dd 0xdbfc4600, 0x3c00004a    ; 00ed0: ds_load_b128 v[60:63], v74 offset:17920
    dd 0xdbfc4400, 0x3800004a    ; 00ed8: ds_load_b128 v[56:59], v74 offset:17408
    dd 0xdbfc4200, 0x3400004a    ; 00ee0: ds_load_b128 v[52:55], v74 offset:16896
    dd 0xdbfc4000, 0x3000004a    ; 00ee8: ds_load_b128 v[48:51], v74 offset:16384
    dd 0xdbfc9000, 0x2000004a    ; 00ef0: ds_load_b128 v[32:35], v74 offset:36864
    dd 0xdbfc9200, 0x2400004a    ; 00ef8: ds_load_b128 v[36:39], v74 offset:37376
    dd 0xdbfc9600, 0x2c00004a    ; 00f00: ds_load_b128 v[44:47], v74 offset:38400
    dd 0xdbfc9400, 0x2800004a    ; 00f08: ds_load_b128 v[40:43], v74 offset:37888
    dd 0xbfc60004    ; 00f10: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202ef6d, 0xcc33005c, 0x05722130    ; 00f14: v_wmma_scale_f32_16x16x128_f8f6f4 v[92:99], v[48:63], v[16:31], v[92:99], v109, v119
    dd 0xbfc60000    ; 00f24: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202ef6d, 0xcc330064, 0x05922120    ; 00f28: v_wmma_scale_f32_16x16x128_f8f6f4 v[100:107], v[32:47], v[16:31], v[100:107], v109, v119
    dd 0x7e000000    ; 00f38: v_nop
    dd 0x7e000000    ; 00f3c: v_nop
    dd 0x7e000000    ; 00f40: v_nop
    dd 0xbf870316    ; 00f44: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xcc294078, 0x0a01015e    ; 00f48: v_pk_add_f32 v[120:121], v[94:95], 0 op_sel_hi:[1,0]
    dd 0xcc29407a, 0x0a010160    ; 00f50: v_pk_add_f32 v[122:123], v[96:97], 0 op_sel_hi:[1,0]
    dd 0xcc29407c, 0x0a010162    ; 00f58: v_pk_add_f32 v[124:125], v[98:99], 0 op_sel_hi:[1,0]
    dd 0xcc29407e, 0x0a01015c    ; 00f60: v_pk_add_f32 v[126:127], v[92:93], 0 op_sel_hi:[1,0]
    dd 0xcc294080, 0x0a01016a    ; 00f68: v_pk_add_f32 v[128:129], v[106:107], 0 op_sel_hi:[1,0]
    dd 0xcc294082, 0x0a010168    ; 00f70: v_pk_add_f32 v[130:131], v[104:105], 0 op_sel_hi:[1,0]
    dd 0xcc294084, 0x0a010166    ; 00f78: v_pk_add_f32 v[132:133], v[102:103], 0 op_sel_hi:[1,0]
    dd 0xcc294086, 0x0a010164    ; 00f80: v_pk_add_f32 v[134:135], v[100:101], 0 op_sel_hi:[1,0]
    dd 0xbfc00000    ; 00f88: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 00f8c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 00f90: s_clause 0x3
    dd 0xee05c07c, 0x00000020, 0x00048056    ; 00f94: global_load_b128 v[32:35], v[86:87], off offset:1152
    dd 0xee05c07c, 0x00000024, 0x0004a056    ; 00fa0: global_load_b128 v[36:39], v[86:87], off offset:1184
    dd 0xee05c07c, 0x00000028, 0x0004c056    ; 00fac: global_load_b128 v[40:43], v[86:87], off offset:1216
    dd 0xee05c07c, 0x0000002c, 0x0004e056    ; 00fb8: global_load_b128 v[44:47], v[86:87], off offset:1248
    dd 0xee05007c, 0x0000006d, 0x00002458    ; 00fc4: global_load_b32 v109, v[88:89], off offset:36
    dd 0xdbfc0e00, 0x1c00004a    ; 00fd0: ds_load_b128 v[28:31], v74 offset:3584
    dd 0xdbfc0c00, 0x1800004a    ; 00fd8: ds_load_b128 v[24:27], v74 offset:3072
    dd 0xdbfc0a00, 0x1400004a    ; 00fe0: ds_load_b128 v[20:23], v74 offset:2560
    dd 0xdbfc0800, 0x1000004a    ; 00fe8: ds_load_b128 v[16:19], v74 offset:2048
    dd 0xdbfc5800, 0x3000004a    ; 00ff0: ds_load_b128 v[48:51], v74 offset:22528
    dd 0xdbfc5a00, 0x3400004a    ; 00ff8: ds_load_b128 v[52:55], v74 offset:23040
    dd 0xdbfc5e00, 0x3c00004a    ; 01000: ds_load_b128 v[60:63], v74 offset:24064
    dd 0xdbfc5c00, 0x3800004a    ; 01008: ds_load_b128 v[56:59], v74 offset:23552
    dd 0xbfc60004    ; 01010: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202d96e, 0xcc33005c, 0x02020110    ; 01014: v_wmma_scale_f32_16x16x128_f8f6f4 v[92:99], v[16:31], v[0:15], 0, v110, v108
    dd 0xbfc60000    ; 01024: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202d96e, 0xcc330064, 0x02020130    ; 01028: v_wmma_scale_f32_16x16x128_f8f6f4 v[100:107], v[48:63], v[0:15], 0, v110, v108
    dd 0xbfc00000    ; 01038: s_wait_loadcnt 0x0
    dd 0xbf882f9f    ; 0103c: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850003    ; 01040: s_clause 0x3
    dd 0xee05c07c, 0x00000010, 0x00010056    ; 01044: global_load_b128 v[16:19], v[86:87], off offset:256
    dd 0xee05c07c, 0x00000014, 0x00012056    ; 01050: global_load_b128 v[20:23], v[86:87], off offset:288
    dd 0xee05c07c, 0x00000018, 0x00014056    ; 0105c: global_load_b128 v[24:27], v[86:87], off offset:320
    dd 0xee05c07c, 0x0000001c, 0x00016056    ; 01068: global_load_b128 v[28:31], v[86:87], off offset:352
    dd 0xbf880f9f    ; 01074: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x0000006c, 0x00000858    ; 01078: global_load_b32 v108, v[88:89], off offset:8
    dd 0xdbfc4e00, 0x0c00004a    ; 01084: ds_load_b128 v[12:15], v74 offset:19968
    dd 0xdbfc4c00, 0x0800004a    ; 0108c: ds_load_b128 v[8:11], v74 offset:19456
    dd 0xdbfc4a00, 0x0400004a    ; 01094: ds_load_b128 v[4:7], v74 offset:18944
    dd 0xdbfc4800, 0x0000004a    ; 0109c: ds_load_b128 v[0:3], v74 offset:18432
    dd 0xdbfc9800, 0x3000004a    ; 010a4: ds_load_b128 v[48:51], v74 offset:38912
    dd 0xdbfc9a00, 0x3400004a    ; 010ac: ds_load_b128 v[52:55], v74 offset:39424
    dd 0xdbfc9e00, 0x3c00004a    ; 010b4: ds_load_b128 v[60:63], v74 offset:40448
    dd 0xdbfc9c00, 0x3800004a    ; 010bc: ds_load_b128 v[56:59], v74 offset:39936
    dd 0xbfc60004    ; 010c4: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202db6f, 0xcc33005c, 0x05724100    ; 010c8: v_wmma_scale_f32_16x16x128_f8f6f4 v[92:99], v[0:15], v[32:47], v[92:99], v111, v109
    dd 0xbfc60000    ; 010d8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202db6f, 0xcc330064, 0x05924130    ; 010dc: v_wmma_scale_f32_16x16x128_f8f6f4 v[100:107], v[48:63], v[32:47], v[100:107], v111, v109
    dd 0x7e000000    ; 010ec: v_nop
    dd 0x7e000000    ; 010f0: v_nop
    dd 0x7e000000    ; 010f4: v_nop
    dd 0xbf870316    ; 010f8: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xcc29406e, 0x1a02c57c    ; 010fc: v_pk_add_f32 v[110:111], v[124:125], v[98:99]
    dd 0xcc29407a, 0x1a02c17a    ; 01104: v_pk_add_f32 v[122:123], v[122:123], v[96:97]
    dd 0xcc294078, 0x1a02bd78    ; 0110c: v_pk_add_f32 v[120:121], v[120:121], v[94:95]
    dd 0xcc29407c, 0x1a02b97e    ; 01114: v_pk_add_f32 v[124:125], v[126:127], v[92:93]
    dd 0xcc294066, 0x1a02cd84    ; 0111c: v_pk_add_f32 v[102:103], v[132:133], v[102:103]
    dd 0xcc294068, 0x1a02d182    ; 01124: v_pk_add_f32 v[104:105], v[130:131], v[104:105]
    dd 0xcc29406a, 0x1a02d580    ; 0112c: v_pk_add_f32 v[106:107], v[128:129], v[106:107]
    dd 0xcc29407e, 0x1a02c986    ; 01134: v_pk_add_f32 v[126:127], v[134:135], v[100:101]
    dd 0xbfc00000    ; 0113c: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01140: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 01144: s_clause 0x3
    dd 0xee05c07c, 0x00000000, 0x00018056    ; 01148: global_load_b128 v[0:3], v[86:87], off offset:384
    dd 0xee05c07c, 0x00000004, 0x0001a056    ; 01154: global_load_b128 v[4:7], v[86:87], off offset:416
    dd 0xee05c07c, 0x00000008, 0x0001c056    ; 01160: global_load_b128 v[8:11], v[86:87], off offset:448
    dd 0xee05c07c, 0x0000000c, 0x0001e056    ; 0116c: global_load_b128 v[12:15], v[86:87], off offset:480
    dd 0xee05007c, 0x00000064, 0x00000c58    ; 01178: global_load_b32 v100, v[88:89], off offset:12
    dd 0xdbfc1600, 0x2c00004a    ; 01184: ds_load_b128 v[44:47], v74 offset:5632
    dd 0xdbfc1400, 0x2800004a    ; 0118c: ds_load_b128 v[40:43], v74 offset:5120
    dd 0xdbfc1200, 0x2400004a    ; 01194: ds_load_b128 v[36:39], v74 offset:4608
    dd 0xdbfc1000, 0x2000004a    ; 0119c: ds_load_b128 v[32:35], v74 offset:4096
    dd 0xdbfc6000, 0x3000004a    ; 011a4: ds_load_b128 v[48:51], v74 offset:24576
    dd 0xdbfc6200, 0x3400004a    ; 011ac: ds_load_b128 v[52:55], v74 offset:25088
    dd 0xdbfc6600, 0x3c00004a    ; 011b4: ds_load_b128 v[60:63], v74 offset:26112
    dd 0xdbfc6400, 0x3800004a    ; 011bc: ds_load_b128 v[56:59], v74 offset:25600
    dd 0xbfc60004    ; 011c4: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202d970, 0xcc33005c, 0x02022120    ; 011c8: v_wmma_scale_f32_16x16x128_f8f6f4 v[92:99], v[32:47], v[16:31], 0, v112, v108
    dd 0xbfc60000    ; 011d8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202d970, 0xcc330020, 0x02022130    ; 011dc: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[48:63], v[16:31], 0, v112, v108
    dd 0x7e000000    ; 011ec: v_nop
    dd 0x7e000000    ; 011f0: v_nop
    dd 0x7e000000    ; 011f4: v_nop
    dd 0xbf870316    ; 011f8: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xcc29406c, 0x1a02bd78    ; 011fc: v_pk_add_f32 v[108:109], v[120:121], v[94:95]
    dd 0xcc294078, 0x1a02c17a    ; 01204: v_pk_add_f32 v[120:121], v[122:123], v[96:97]
    dd 0xcc29406e, 0x1a02c56e    ; 0120c: v_pk_add_f32 v[110:111], v[110:111], v[98:99]
    dd 0xcc29407a, 0x1a02b97c    ; 01214: v_pk_add_f32 v[122:123], v[124:125], v[92:93]
    dd 0xcc29406a, 0x1a024d6a    ; 0121c: v_pk_add_f32 v[106:107], v[106:107], v[38:39]
    dd 0xcc294068, 0x1a024968    ; 01224: v_pk_add_f32 v[104:105], v[104:105], v[36:37]
    dd 0xcc294066, 0x1a024566    ; 0122c: v_pk_add_f32 v[102:103], v[102:103], v[34:35]
    dd 0xcc29407c, 0x1a02417e    ; 01234: v_pk_add_f32 v[124:125], v[126:127], v[32:33]
    dd 0xbfc00000    ; 0123c: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01240: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 01244: s_clause 0x3
    dd 0xee05c07c, 0x00000010, 0x00020056    ; 01248: global_load_b128 v[16:19], v[86:87], off offset:512
    dd 0xee05c07c, 0x00000014, 0x00022056    ; 01254: global_load_b128 v[20:23], v[86:87], off offset:544
    dd 0xee05c07c, 0x00000018, 0x00024056    ; 01260: global_load_b128 v[24:27], v[86:87], off offset:576
    dd 0xee05c07c, 0x0000001c, 0x00026056    ; 0126c: global_load_b128 v[28:31], v[86:87], off offset:608
    dd 0xee05007c, 0x00000065, 0x00001058    ; 01278: global_load_b32 v101, v[88:89], off offset:16
    dd 0xdbfc1e00, 0x2c00004a    ; 01284: ds_load_b128 v[44:47], v74 offset:7680
    dd 0xdbfc1c00, 0x2800004a    ; 0128c: ds_load_b128 v[40:43], v74 offset:7168
    dd 0xdbfc1a00, 0x2400004a    ; 01294: ds_load_b128 v[36:39], v74 offset:6656
    dd 0xdbfc1800, 0x2000004a    ; 0129c: ds_load_b128 v[32:35], v74 offset:6144
    dd 0xdbfc6800, 0x3000004a    ; 012a4: ds_load_b128 v[48:51], v74 offset:26624
    dd 0xdbfc6a00, 0x3400004a    ; 012ac: ds_load_b128 v[52:55], v74 offset:27136
    dd 0xdbfc6e00, 0x3c00004a    ; 012b4: ds_load_b128 v[60:63], v74 offset:28160
    dd 0xdbfc6c00, 0x3800004a    ; 012bc: ds_load_b128 v[56:59], v74 offset:27648
    dd 0xbfc60004    ; 012c4: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202c971, 0xcc33005c, 0x02020120    ; 012c8: v_wmma_scale_f32_16x16x128_f8f6f4 v[92:99], v[32:47], v[0:15], 0, v113, v100
    dd 0xbfc60000    ; 012d8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c971, 0xcc330020, 0x02020130    ; 012dc: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[48:63], v[0:15], 0, v113, v100
    dd 0x7e000000    ; 012ec: v_nop
    dd 0x7e000000    ; 012f0: v_nop
    dd 0x7e000000    ; 012f4: v_nop
    dd 0xbf870316    ; 012f8: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xcc29406e, 0x1a02c56e    ; 012fc: v_pk_add_f32 v[110:111], v[110:111], v[98:99]
    dd 0xcc294070, 0x1a02c178    ; 01304: v_pk_add_f32 v[112:113], v[120:121], v[96:97]
    dd 0xcc29406c, 0x1a02bd6c    ; 0130c: v_pk_add_f32 v[108:109], v[108:109], v[94:95]
    dd 0xcc294078, 0x1a02b97a    ; 01314: v_pk_add_f32 v[120:121], v[122:123], v[92:93]
    dd 0xcc294066, 0x1a024566    ; 0131c: v_pk_add_f32 v[102:103], v[102:103], v[34:35]
    dd 0xcc294068, 0x1a024968    ; 01324: v_pk_add_f32 v[104:105], v[104:105], v[36:37]
    dd 0xcc29406a, 0x1a024d6a    ; 0132c: v_pk_add_f32 v[106:107], v[106:107], v[38:39]
    dd 0xcc29407a, 0x1a02417c    ; 01334: v_pk_add_f32 v[122:123], v[124:125], v[32:33]
    dd 0xbfc00000    ; 0133c: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01340: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 01344: s_clause 0x3
    dd 0xee05c07c, 0x00000020, 0x00028056    ; 01348: global_load_b128 v[32:35], v[86:87], off offset:640
    dd 0xee05c07c, 0x00000024, 0x0002a056    ; 01354: global_load_b128 v[36:39], v[86:87], off offset:672
    dd 0xee05c07c, 0x00000028, 0x0002c056    ; 01360: global_load_b128 v[40:43], v[86:87], off offset:704
    dd 0xee05c07c, 0x0000002c, 0x0002e056    ; 0136c: global_load_b128 v[44:47], v[86:87], off offset:736
    dd 0xee05007c, 0x00000064, 0x00001458    ; 01378: global_load_b32 v100, v[88:89], off offset:20
    dd 0xdbfc2600, 0x0c00004a    ; 01384: ds_load_b128 v[12:15], v74 offset:9728
    dd 0xdbfc2400, 0x0800004a    ; 0138c: ds_load_b128 v[8:11], v74 offset:9216
    dd 0xdbfc2200, 0x0400004a    ; 01394: ds_load_b128 v[4:7], v74 offset:8704
    dd 0xdbfc2000, 0x0000004a    ; 0139c: ds_load_b128 v[0:3], v74 offset:8192
    dd 0xdbfc7000, 0x3000004a    ; 013a4: ds_load_b128 v[48:51], v74 offset:28672
    dd 0xdbfc7200, 0x3400004a    ; 013ac: ds_load_b128 v[52:55], v74 offset:29184
    dd 0xdbfc7600, 0x3c00004a    ; 013b4: ds_load_b128 v[60:63], v74 offset:30208
    dd 0xdbfc7400, 0x3800004a    ; 013bc: ds_load_b128 v[56:59], v74 offset:29696
    dd 0xbfc60004    ; 013c4: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202cb72, 0xcc33005c, 0x02022100    ; 013c8: v_wmma_scale_f32_16x16x128_f8f6f4 v[92:99], v[0:15], v[16:31], 0, v114, v101
    dd 0xbfc60000    ; 013d8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202cb72, 0xcc330000, 0x02022130    ; 013dc: v_wmma_scale_f32_16x16x128_f8f6f4 v[0:7], v[48:63], v[16:31], 0, v114, v101
    dd 0x7e000000    ; 013ec: v_nop
    dd 0x7e000000    ; 013f0: v_nop
    dd 0x7e000000    ; 013f4: v_nop
    dd 0xbf870316    ; 013f8: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xcc29406c, 0x1a02bd6c    ; 013fc: v_pk_add_f32 v[108:109], v[108:109], v[94:95]
    dd 0xcc294070, 0x1a02c170    ; 01404: v_pk_add_f32 v[112:113], v[112:113], v[96:97]
    dd 0xcc29406e, 0x1a02c56e    ; 0140c: v_pk_add_f32 v[110:111], v[110:111], v[98:99]
    dd 0xcc294078, 0x1a02b978    ; 01414: v_pk_add_f32 v[120:121], v[120:121], v[92:93]
    dd 0xcc29406a, 0x1a020d6a    ; 0141c: v_pk_add_f32 v[106:107], v[106:107], v[6:7]
    dd 0xcc294068, 0x1a020968    ; 01424: v_pk_add_f32 v[104:105], v[104:105], v[4:5]
    dd 0xcc294066, 0x1a020566    ; 0142c: v_pk_add_f32 v[102:103], v[102:103], v[2:3]
    dd 0xcc29407a, 0x1a02017a    ; 01434: v_pk_add_f32 v[122:123], v[122:123], v[0:1]
    dd 0xbfc00000    ; 0143c: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01440: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 01444: s_clause 0x3
    dd 0xee05c07c, 0x00000000, 0x00030056    ; 01448: global_load_b128 v[0:3], v[86:87], off offset:768
    dd 0xee05c07c, 0x00000004, 0x00032056    ; 01454: global_load_b128 v[4:7], v[86:87], off offset:800
    dd 0xee05c07c, 0x00000008, 0x00034056    ; 01460: global_load_b128 v[8:11], v[86:87], off offset:832
    dd 0xee05c07c, 0x0000000c, 0x00036056    ; 0146c: global_load_b128 v[12:15], v[86:87], off offset:864
    dd 0xee05007c, 0x00000065, 0x00001858    ; 01478: global_load_b32 v101, v[88:89], off offset:24
    dd 0xdbfc2e00, 0x1c00004a    ; 01484: ds_load_b128 v[28:31], v74 offset:11776
    dd 0xdbfc2c00, 0x1800004a    ; 0148c: ds_load_b128 v[24:27], v74 offset:11264
    dd 0xdbfc2a00, 0x1400004a    ; 01494: ds_load_b128 v[20:23], v74 offset:10752
    dd 0xdbfc2800, 0x1000004a    ; 0149c: ds_load_b128 v[16:19], v74 offset:10240
    dd 0xdbfc7800, 0x3000004a    ; 014a4: ds_load_b128 v[48:51], v74 offset:30720
    dd 0xdbfc7a00, 0x3400004a    ; 014ac: ds_load_b128 v[52:55], v74 offset:31232
    dd 0xdbfc7e00, 0x3c00004a    ; 014b4: ds_load_b128 v[60:63], v74 offset:32256
    dd 0xdbfc7c00, 0x3800004a    ; 014bc: ds_load_b128 v[56:59], v74 offset:31744
    dd 0xbfc60004    ; 014c4: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202c973, 0xcc33005c, 0x02024110    ; 014c8: v_wmma_scale_f32_16x16x128_f8f6f4 v[92:99], v[16:31], v[32:47], 0, v115, v100
    dd 0xbfc60000    ; 014d8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c973, 0xcc330010, 0x02024130    ; 014dc: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[48:63], v[32:47], 0, v115, v100
    dd 0x7e000000    ; 014ec: v_nop
    dd 0x7e000000    ; 014f0: v_nop
    dd 0x7e000000    ; 014f4: v_nop
    dd 0xbf870316    ; 014f8: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xcc29406e, 0x1a02c56e    ; 014fc: v_pk_add_f32 v[110:111], v[110:111], v[98:99]
    dd 0xcc294070, 0x1a02c170    ; 01504: v_pk_add_f32 v[112:113], v[112:113], v[96:97]
    dd 0xcc29406c, 0x1a02bd6c    ; 0150c: v_pk_add_f32 v[108:109], v[108:109], v[94:95]
    dd 0xcc294072, 0x1a02b978    ; 01514: v_pk_add_f32 v[114:115], v[120:121], v[92:93]
    dd 0xcc294066, 0x1a022566    ; 0151c: v_pk_add_f32 v[102:103], v[102:103], v[18:19]
    dd 0xcc294068, 0x1a022968    ; 01524: v_pk_add_f32 v[104:105], v[104:105], v[20:21]
    dd 0xcc29406a, 0x1a022d6a    ; 0152c: v_pk_add_f32 v[106:107], v[106:107], v[22:23]
    dd 0xcc294078, 0x1a02217a    ; 01534: v_pk_add_f32 v[120:121], v[122:123], v[16:17]
    dd 0xbfc00000    ; 0153c: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01540: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 01544: s_clause 0x3
    dd 0xee05c07c, 0x00000010, 0x00038056    ; 01548: global_load_b128 v[16:19], v[86:87], off offset:896
    dd 0xee05c07c, 0x00000014, 0x0003a056    ; 01554: global_load_b128 v[20:23], v[86:87], off offset:928
    dd 0xee05c07c, 0x00000018, 0x0003c056    ; 01560: global_load_b128 v[24:27], v[86:87], off offset:960
    dd 0xee05c07c, 0x0000001c, 0x0003e056    ; 0156c: global_load_b128 v[28:31], v[86:87], off offset:992
    dd 0xee05007c, 0x00000064, 0x00001c58    ; 01578: global_load_b32 v100, v[88:89], off offset:28
    dd 0xdbfc3600, 0x2c00004a    ; 01584: ds_load_b128 v[44:47], v74 offset:13824
    dd 0xdbfc3400, 0x2800004a    ; 0158c: ds_load_b128 v[40:43], v74 offset:13312
    dd 0xdbfc3200, 0x2400004a    ; 01594: ds_load_b128 v[36:39], v74 offset:12800
    dd 0xdbfc3000, 0x2000004a    ; 0159c: ds_load_b128 v[32:35], v74 offset:12288
    dd 0xdbfc8000, 0x3000004a    ; 015a4: ds_load_b128 v[48:51], v74 offset:32768
    dd 0xdbfc8200, 0x3400004a    ; 015ac: ds_load_b128 v[52:55], v74 offset:33280
    dd 0xdbfc8600, 0x3c00004a    ; 015b4: ds_load_b128 v[60:63], v74 offset:34304
    dd 0xdbfc8400, 0x3800004a    ; 015bc: ds_load_b128 v[56:59], v74 offset:33792
    dd 0xbfc60004    ; 015c4: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202cb74, 0xcc33005c, 0x02020120    ; 015c8: v_wmma_scale_f32_16x16x128_f8f6f4 v[92:99], v[32:47], v[0:15], 0, v116, v101
    dd 0xbfc60000    ; 015d8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202cb74, 0xcc330020, 0x02020130    ; 015dc: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[48:63], v[0:15], 0, v116, v101
    dd 0x7e000000    ; 015ec: v_nop
    dd 0x7e000000    ; 015f0: v_nop
    dd 0x7e000000    ; 015f4: v_nop
    dd 0x7e000000    ; 015f8: v_nop
    dd 0xbf870006    ; 015fc: s_delay_alu instid0(TRANS32_DEP_2)
    dd 0xcc294034, 0x1a02bd6c    ; 01600: v_pk_add_f32 v[52:53], v[108:109], v[94:95]
    dd 0xcc294032, 0x1a02c170    ; 01608: v_pk_add_f32 v[50:51], v[112:113], v[96:97]
    dd 0xcc294030, 0x1a02c56e    ; 01610: v_pk_add_f32 v[48:49], v[110:111], v[98:99]
    dd 0xcc29403e, 0x1a02b972    ; 01618: v_pk_add_f32 v[62:63], v[114:115], v[92:93]
    dd 0xbfc50001    ; 01620: s_wait_xcnt 0x1
    dd 0xbf88ff83    ; 01624: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc294056, 0x1a024d6a    ; 01628: v_pk_add_f32 v[86:87], v[106:107], v[38:39]
    dd 0xbfc50000    ; 01630: s_wait_xcnt 0x0
    dd 0xcc294058, 0x1a024968    ; 01634: v_pk_add_f32 v[88:89], v[104:105], v[36:37]
    dd 0xcc294066, 0x1a024566    ; 0163c: v_pk_add_f32 v[102:103], v[102:103], v[34:35]
    dd 0xcc294068, 0x1a024178    ; 01644: v_pk_add_f32 v[104:105], v[120:121], v[32:33]
    dd 0xbfc00000    ; 0164c: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01650: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3e00, 0x0c00004a    ; 01654: ds_load_b128 v[12:15], v74 offset:15872
    dd 0xdbfc3800, 0x0000004a    ; 0165c: ds_load_b128 v[0:3], v74 offset:14336
    dd 0xdbfc3a00, 0x0400004a    ; 01664: ds_load_b128 v[4:7], v74 offset:14848
    dd 0xdbfc3c00, 0x0800004a    ; 0166c: ds_load_b128 v[8:11], v74 offset:15360
    dd 0xdbfc8e00, 0x2c00004a    ; 01674: ds_load_b128 v[44:47], v74 offset:36352
    dd 0xdbfc8c00, 0x2800004a    ; 0167c: ds_load_b128 v[40:43], v74 offset:35840
    dd 0xdbfc8800, 0x2000004a    ; 01684: ds_load_b128 v[32:35], v74 offset:34816
    dd 0xdbfc8a00, 0x2400004a    ; 0168c: ds_load_b128 v[36:39], v74 offset:35328
    dd 0xbfc60004    ; 01694: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202c976, 0xcc330036, 0x02022100    ; 01698: v_wmma_scale_f32_16x16x128_f8f6f4 v[54:61], v[0:15], v[16:31], 0, v118, v100
    dd 0xbfc60000    ; 016a8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c976, 0xcc33005c, 0x02022120    ; 016ac: v_wmma_scale_f32_16x16x128_f8f6f4 v[92:99], v[32:47], v[16:31], 0, v118, v100
    dd 0x7e000000    ; 016bc: v_nop
    dd 0x7e000000    ; 016c0: v_nop
    dd 0x7e000000    ; 016c4: v_nop
    dd 0xbf870316    ; 016c8: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_2)
    dd 0xcc294030, 0x1a027930    ; 016cc: v_pk_add_f32 v[48:49], v[48:49], v[60:61]
    dd 0xcc294032, 0x1a027532    ; 016d4: v_pk_add_f32 v[50:51], v[50:51], v[58:59]
    dd 0xcc294034, 0x1a027134    ; 016dc: v_pk_add_f32 v[52:53], v[52:53], v[56:57]
    dd 0xcc294008, 0x1a026d3e    ; 016e4: v_pk_add_f32 v[8:9], v[62:63], v[54:55]
    dd 0xcc294004, 0x1a02bd66    ; 016ec: v_pk_add_f32 v[4:5], v[102:103], v[94:95]
    dd 0xcc294002, 0x1a02c158    ; 016f4: v_pk_add_f32 v[2:3], v[88:89], v[96:97]
    dd 0xcc294000, 0x1a02c556    ; 016fc: v_pk_add_f32 v[0:1], v[86:87], v[98:99]
    dd 0xcc294006, 0x1a02b968    ; 01704: v_pk_add_f32 v[6:7], v[104:105], v[92:93]
    dd 0xcf555090, 0x00080090, 0x17000916    ; 0170c: v_dual_lshrrev_b32 v22, 16, v8 :: v_dual_lshrrev_b32 v23, 16, v9
    dd 0xcf555090, 0x00340090, 0x15003514    ; 01718: v_dual_lshrrev_b32 v20, 16, v52 :: v_dual_lshrrev_b32 v21, 16, v53
    dd 0xcf555090, 0x00320090, 0x13003312    ; 01724: v_dual_lshrrev_b32 v18, 16, v50 :: v_dual_lshrrev_b32 v19, 16, v51
    dd 0xcf555090, 0x00300090, 0x11003110    ; 01730: v_dual_lshrrev_b32 v16, 16, v48 :: v_dual_lshrrev_b32 v17, 16, v49
    dd 0xcf555090, 0x00060090, 0x0f00070e    ; 0173c: v_dual_lshrrev_b32 v14, 16, v6 :: v_dual_lshrrev_b32 v15, 16, v7
    dd 0xcf555090, 0x00040090, 0x0d00050c    ; 01748: v_dual_lshrrev_b32 v12, 16, v4 :: v_dual_lshrrev_b32 v13, 16, v5
    dd 0xcf555090, 0x00020090, 0x0b00030a    ; 01754: v_dual_lshrrev_b32 v10, 16, v2 :: v_dual_lshrrev_b32 v11, 16, v3
    dd 0xbfa10092    ; 01760: s_cbranch_scc0 146
    dd 0x362c2c81    ; 01764: v_and_b32_e32 v22, 1, v22
    dd 0x362e2e81    ; 01768: v_and_b32_e32 v23, 1, v23
    dd 0x36282881    ; 0176c: v_and_b32_e32 v20, 1, v20
    dd 0x362a2a81    ; 01770: v_and_b32_e32 v21, 1, v21
    dd 0x36242481    ; 01774: v_and_b32_e32 v18, 1, v18
    dd 0x36262681    ; 01778: v_and_b32_e32 v19, 1, v19
    dd 0x36202081    ; 0177c: v_and_b32_e32 v16, 1, v16
    dd 0x36222281    ; 01780: v_and_b32_e32 v17, 1, v17
    dd 0x361c1c81    ; 01784: v_and_b32_e32 v14, 1, v14
    dd 0x361e1e81    ; 01788: v_and_b32_e32 v15, 1, v15
    dd 0x36181881    ; 0178c: v_and_b32_e32 v12, 1, v12
    dd 0x361a1a81    ; 01790: v_and_b32_e32 v13, 1, v13
    dd 0x36141481    ; 01794: v_and_b32_e32 v10, 1, v10
    dd 0x36161681    ; 01798: v_and_b32_e32 v11, 1, v11
    dd 0xd6100018, 0x02052100    ; 0179c: v_bfe_u32 v24, v0, 16, 1
    dd 0xd6550008, 0x03fe2d08, 0x00007fff    ; 017a4: v_add3_u32 v8, v8, v22, 0x7fff
    dd 0xd6550009, 0x03fe2f09, 0x00007fff    ; 017b0: v_add3_u32 v9, v9, v23, 0x7fff
    dd 0xd6550014, 0x03fe2934, 0x00007fff    ; 017bc: v_add3_u32 v20, v52, v20, 0x7fff
    dd 0xd6550015, 0x03fe2b35, 0x00007fff    ; 017c8: v_add3_u32 v21, v53, v21, 0x7fff
    dd 0xd6550012, 0x03fe2532, 0x00007fff    ; 017d4: v_add3_u32 v18, v50, v18, 0x7fff
    dd 0xd6550013, 0x03fe2733, 0x00007fff    ; 017e0: v_add3_u32 v19, v51, v19, 0x7fff
    dd 0xd6550010, 0x03fe2130, 0x00007fff    ; 017ec: v_add3_u32 v16, v48, v16, 0x7fff
    dd 0xd6550011, 0x03fe2331, 0x00007fff    ; 017f8: v_add3_u32 v17, v49, v17, 0x7fff
    dd 0xd6550006, 0x03fe1d06, 0x00007fff    ; 01804: v_add3_u32 v6, v6, v14, 0x7fff
    dd 0xd655000e, 0x03fe1f07, 0x00007fff    ; 01810: v_add3_u32 v14, v7, v15, 0x7fff
    dd 0xd655000f, 0x03fe1904, 0x00007fff    ; 0181c: v_add3_u32 v15, v4, v12, 0x7fff
    dd 0xd6550016, 0x03fe1b05, 0x00007fff    ; 01828: v_add3_u32 v22, v5, v13, 0x7fff
    dd 0xd6550017, 0x03fe1502, 0x00007fff    ; 01834: v_add3_u32 v23, v2, v10, 0x7fff
    dd 0xd6550019, 0x03fe1703, 0x00007fff    ; 01840: v_add3_u32 v25, v3, v11, 0x7fff
    dd 0xd6550000, 0x03fe3100, 0x00007fff    ; 0184c: v_add3_u32 v0, v0, v24, 0x7fff
    dd 0x360610ff, 0xffff0000    ; 01858: v_and_b32_e32 v3, 0xffff0000, v8
    dd 0x360412ff, 0xffff0000    ; 01860: v_and_b32_e32 v2, 0xffff0000, v9
    dd 0x361628ff, 0xffff0000    ; 01868: v_and_b32_e32 v11, 0xffff0000, v20
    dd 0x36142aff, 0xffff0000    ; 01870: v_and_b32_e32 v10, 0xffff0000, v21
    dd 0x360a24ff, 0xffff0000    ; 01878: v_and_b32_e32 v5, 0xffff0000, v18
    dd 0x360826ff, 0xffff0000    ; 01880: v_and_b32_e32 v4, 0xffff0000, v19
    dd 0x361a20ff, 0xffff0000    ; 01888: v_and_b32_e32 v13, 0xffff0000, v16
    dd 0x361822ff, 0xffff0000    ; 01890: v_and_b32_e32 v12, 0xffff0000, v17
    dd 0x360e0cff, 0xffff0000    ; 01898: v_and_b32_e32 v7, 0xffff0000, v6
    dd 0x360c1cff, 0xffff0000    ; 018a0: v_and_b32_e32 v6, 0xffff0000, v14
    dd 0x361e1eff, 0xffff0000    ; 018a8: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x361c2cff, 0xffff0000    ; 018b0: v_and_b32_e32 v14, 0xffff0000, v22
    dd 0x36122eff, 0xffff0000    ; 018b8: v_and_b32_e32 v9, 0xffff0000, v23
    dd 0x361032ff, 0xffff0000    ; 018c0: v_and_b32_e32 v8, 0xffff0000, v25
    dd 0xd4140300, 0x02020503    ; 018c8: v_cmp_gt_f32_e64 s0, |v3|, |v2|
    dd 0xd4140301, 0x0202150b    ; 018d0: v_cmp_gt_f32_e64 s1, |v11|, |v10|
    dd 0xd4140302, 0x02020905    ; 018d8: v_cmp_gt_f32_e64 s2, |v5|, |v4|
    dd 0xd4140303, 0x0202190d    ; 018e0: v_cmp_gt_f32_e64 s3, |v13|, |v12|
    dd 0xd4140304, 0x02020d07    ; 018e8: v_cmp_gt_f32_e64 s4, |v7|, |v6|
    dd 0xd4140305, 0x02021d0f    ; 018f0: v_cmp_gt_f32_e64 s5, |v15|, |v14|
    dd 0xd4140306, 0x02021109    ; 018f8: v_cmp_gt_f32_e64 s6, |v9|, |v8|
    dd 0xd5010010, 0x00020702    ; 01900: v_cndmask_b32_e64 v16, v2, v3, s0
    dd 0xcf24910a, 0x010b0104, 0x12020511    ; 01908: v_dual_cndmask_b32 v17, v10, v11, s1 :: v_dual_cndmask_b32 v18, v4, v5, s2
    dd 0xcf24910c, 0x030d0106, 0x14040713    ; 01914: v_dual_cndmask_b32 v19, v12, v13, s3 :: v_dual_cndmask_b32 v20, v6, v7, s4
    dd 0xbf870194    ; 01920: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf24910e, 0x050f0108, 0x16060915    ; 01924: v_dual_cndmask_b32 v21, v14, v15, s5 :: v_dual_cndmask_b32 v22, v8, v9, s6
    dd 0xd4140300, 0x02022310    ; 01930: v_cmp_gt_f32_e64 s0, |v16|, |v17|
    dd 0xbf870091    ; 01938: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010010, 0x00022111    ; 0193c: v_cndmask_b32_e64 v16, v17, v16, s0
    dd 0xd4140300, 0x02022510    ; 01944: v_cmp_gt_f32_e64 s0, |v16|, |v18|
    dd 0xbf870091    ; 0194c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010010, 0x00022112    ; 01950: v_cndmask_b32_e64 v16, v18, v16, s0
    dd 0xd4140300, 0x02022710    ; 01958: v_cmp_gt_f32_e64 s0, |v16|, |v19|
    dd 0xbf870091    ; 01960: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010010, 0x00022113    ; 01964: v_cndmask_b32_e64 v16, v19, v16, s0
    dd 0xd4140300, 0x02022910    ; 0196c: v_cmp_gt_f32_e64 s0, |v16|, |v20|
    dd 0xbf870091    ; 01974: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010010, 0x00022114    ; 01978: v_cndmask_b32_e64 v16, v20, v16, s0
    dd 0xd4140300, 0x02022b10    ; 01980: v_cmp_gt_f32_e64 s0, |v16|, |v21|
    dd 0xbf870091    ; 01988: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010010, 0x00022115    ; 0198c: v_cndmask_b32_e64 v16, v21, v16, s0
    dd 0xd4140300, 0x02022d10    ; 01994: v_cmp_gt_f32_e64 s0, |v16|, |v22|
    dd 0xbf870001    ; 0199c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010310, 0x00022116    ; 019a0: v_cndmask_b32_e64 v16, |v22|, |v16|, s0
    dd 0xbfa00184    ; 019a8: s_branch 388
    dd 0x3e309888    ; 019ac: v_lshlrev_b64_e32 v[24:25], 8, v[76:77]
    dd 0x36402e81    ; 019b0: v_and_b32_e32 v32, 1, v23
    dd 0x36422c81    ; 019b4: v_and_b32_e32 v33, 1, v22
    dd 0x36442a81    ; 019b8: v_and_b32_e32 v34, 1, v21
    dd 0x36462881    ; 019bc: v_and_b32_e32 v35, 1, v20
    dd 0x36482681    ; 019c0: v_and_b32_e32 v36, 1, v19
    dd 0x503c3150    ; 019c4: v_add_nc_u64_e32 v[30:31], v[80:81], v[24:25]
    dd 0x364a2481    ; 019c8: v_and_b32_e32 v37, 1, v18
    dd 0x364c2281    ; 019cc: v_and_b32_e32 v38, 1, v17
    dd 0x364e2081    ; 019d0: v_and_b32_e32 v39, 1, v16
    dd 0x36501e81    ; 019d4: v_and_b32_e32 v40, 1, v15
    dd 0x36521c81    ; 019d8: v_and_b32_e32 v41, 1, v14
    dd 0xbf880f9f    ; 019dc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 019e0: s_clause 0x3
    dd 0xee05c07c, 0x0000000e, 0x0000101e    ; 019e4: global_load_b128 v[14:17], v[30:31], off offset:16
    dd 0xee05c07c, 0x00000012, 0x0000001e    ; 019f0: global_load_b128 v[18:21], v[30:31], off
    dd 0xee05c07c, 0x00000016, 0x0000501e    ; 019fc: global_load_b128 v[22:25], v[30:31], off offset:80
    dd 0xee05c07c, 0x0000001a, 0x0000401e    ; 01a08: global_load_b128 v[26:29], v[30:31], off offset:64
    dd 0x361a1a81    ; 01a14: v_and_b32_e32 v13, 1, v13
    dd 0x36181881    ; 01a18: v_and_b32_e32 v12, 1, v12
    dd 0x36161681    ; 01a1c: v_and_b32_e32 v11, 1, v11
    dd 0xbfc50000    ; 01a20: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 01a24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552090, 0x00010081, 0x0a400a1e    ; 01a28: v_dual_lshrrev_b32 v30, 16, v1 :: v_dual_bitop2_b32 v10, 1, v10 bitop3:0x40
    dd 0x323e0090    ; 01a34: v_lshrrev_b32_e32 v31, 16, v0
    dd 0xd6550009, 0x03fe4109, 0x00007fff    ; 01a38: v_add3_u32 v9, v9, v32, 0x7fff
    dd 0xd6550008, 0x03fe4308, 0x00007fff    ; 01a44: v_add3_u32 v8, v8, v33, 0x7fff
    dd 0xd6550020, 0x03fe4535, 0x00007fff    ; 01a50: v_add3_u32 v32, v53, v34, 0x7fff
    dd 0xd6550021, 0x03fe4734, 0x00007fff    ; 01a5c: v_add3_u32 v33, v52, v35, 0x7fff
    dd 0xd6550022, 0x03fe4933, 0x00007fff    ; 01a68: v_add3_u32 v34, v51, v36, 0x7fff
    dd 0xd6550023, 0x03fe4b32, 0x00007fff    ; 01a74: v_add3_u32 v35, v50, v37, 0x7fff
    dd 0xd6550024, 0x03fe4d31, 0x00007fff    ; 01a80: v_add3_u32 v36, v49, v38, 0x7fff
    dd 0xd6550025, 0x03fe4f30, 0x00007fff    ; 01a8c: v_add3_u32 v37, v48, v39, 0x7fff
    dd 0xd6550007, 0x03fe5107, 0x00007fff    ; 01a98: v_add3_u32 v7, v7, v40, 0x7fff
    dd 0xd6550006, 0x03fe5306, 0x00007fff    ; 01aa4: v_add3_u32 v6, v6, v41, 0x7fff
    dd 0xd6550026, 0x03fe1b05, 0x00007fff    ; 01ab0: v_add3_u32 v38, v5, v13, 0x7fff
    dd 0xd6550027, 0x03fe1904, 0x00007fff    ; 01abc: v_add3_u32 v39, v4, v12, 0x7fff
    dd 0xd6550028, 0x03fe1703, 0x00007fff    ; 01ac8: v_add3_u32 v40, v3, v11, 0x7fff
    dd 0xd6550029, 0x03fe1502, 0x00007fff    ; 01ad4: v_add3_u32 v41, v2, v10, 0x7fff
    dd 0x36543c81    ; 01ae0: v_and_b32_e32 v42, 1, v30
    dd 0x36563e81    ; 01ae4: v_and_b32_e32 v43, 1, v31
    dd 0x360612ff, 0xffff0000    ; 01ae8: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x360410ff, 0xffff0000    ; 01af0: v_and_b32_e32 v2, 0xffff0000, v8
    dd 0x361640ff, 0xffff0000    ; 01af8: v_and_b32_e32 v11, 0xffff0000, v32
    dd 0x361442ff, 0xffff0000    ; 01b00: v_and_b32_e32 v10, 0xffff0000, v33
    dd 0x360a44ff, 0xffff0000    ; 01b08: v_and_b32_e32 v5, 0xffff0000, v34
    dd 0x360846ff, 0xffff0000    ; 01b10: v_and_b32_e32 v4, 0xffff0000, v35
    dd 0x361a48ff, 0xffff0000    ; 01b18: v_and_b32_e32 v13, 0xffff0000, v36
    dd 0x36184aff, 0xffff0000    ; 01b20: v_and_b32_e32 v12, 0xffff0000, v37
    dd 0x360e0eff, 0xffff0000    ; 01b28: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x360c0cff, 0xffff0000    ; 01b30: v_and_b32_e32 v6, 0xffff0000, v6
    dd 0x363e4cff, 0xffff0000    ; 01b38: v_and_b32_e32 v31, 0xffff0000, v38
    dd 0x363c4eff, 0xffff0000    ; 01b40: v_and_b32_e32 v30, 0xffff0000, v39
    dd 0x361250ff, 0xffff0000    ; 01b48: v_and_b32_e32 v9, 0xffff0000, v40
    dd 0x361052ff, 0xffff0000    ; 01b50: v_and_b32_e32 v8, 0xffff0000, v41
    dd 0xd6550001, 0x03fe5501, 0x00007fff    ; 01b58: v_add3_u32 v1, v1, v42, 0x7fff
    dd 0xd6550000, 0x03fe5700, 0x00007fff    ; 01b64: v_add3_u32 v0, v0, v43, 0x7fff
    dd 0xbf870112    ; 01b70: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x364202ff, 0xffff0000    ; 01b74: v_and_b32_e32 v33, 0xffff0000, v1
    dd 0x364000ff, 0xffff0000    ; 01b7c: v_and_b32_e32 v32, 0xffff0000, v0
    dd 0xbfc00003    ; 01b84: s_wait_loadcnt 0x3
    dd 0xcc284800, 0x0202090e    ; 01b88: v_pk_mul_f32 v[0:1], v[14:15], v[4:5] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xbfc00002    ; 01b90: s_wait_loadcnt 0x2
    dd 0xcc284822, 0x02020512    ; 01b94: v_pk_mul_f32 v[34:35], v[18:19], v[2:3] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xcc285002, 0x1a020512    ; 01b9c: v_pk_mul_f32 v[2:3], v[18:19], v[2:3] op_sel:[0,1]
    dd 0xcc285012, 0x1a021514    ; 01ba4: v_pk_mul_f32 v[18:19], v[20:21], v[10:11] op_sel:[0,1]
    dd 0xcc285004, 0x1a02090e    ; 01bac: v_pk_mul_f32 v[4:5], v[14:15], v[4:5] op_sel:[0,1]
    dd 0xcc28500e, 0x1a021910    ; 01bb4: v_pk_mul_f32 v[14:15], v[16:17], v[12:13] op_sel:[0,1]
    dd 0xbfc00000    ; 01bbc: s_wait_loadcnt 0x0
    dd 0xcc284824, 0x02020d1a    ; 01bc0: v_pk_mul_f32 v[36:37], v[26:27], v[6:7] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xcc285006, 0x1a020d1a    ; 01bc8: v_pk_mul_f32 v[6:7], v[26:27], v[6:7] op_sel:[0,1]
    dd 0xcc28501a, 0x1a023d1c    ; 01bd0: v_pk_mul_f32 v[26:27], v[28:29], v[30:31] op_sel:[0,1]
    dd 0xcc284826, 0x02021116    ; 01bd8: v_pk_mul_f32 v[38:39], v[22:23], v[8:9] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xcc285008, 0x1a021116    ; 01be0: v_pk_mul_f32 v[8:9], v[22:23], v[8:9] op_sel:[0,1]
    dd 0xc8c64118, 0x2a2a4319    ; 01be8: v_dual_mul_f32 v42, v24, v32 :: v_dual_mul_f32 v43, v25, v33
    dd 0xcc294016, 0x1a020522    ; 01bf0: v_pk_add_f32 v[22:23], v[34:35], v[2:3]
    dd 0xcc294202, 0x5a020522    ; 01bf8: v_pk_add_f32 v[2:3], v[34:35], v[2:3] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294022, 0x1a020900    ; 01c00: v_pk_add_f32 v[34:35], v[0:1], v[4:5]
    dd 0xcc294200, 0x5a020900    ; 01c08: v_pk_add_f32 v[0:1], v[0:1], v[4:5] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294028, 0x1a020d24    ; 01c10: v_pk_add_f32 v[40:41], v[36:37], v[6:7]
    dd 0xcc294206, 0x5a020d24    ; 01c18: v_pk_add_f32 v[6:7], v[36:37], v[6:7] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294024, 0x1a021126    ; 01c20: v_pk_add_f32 v[36:37], v[38:39], v[8:9]
    dd 0xcc294208, 0x5a021126    ; 01c28: v_pk_add_f32 v[8:9], v[38:39], v[8:9] neg_lo:[0,1] neg_hi:[0,1]
    dd 0x0800572a    ; 01c30: v_sub_f32_e32 v0, v42, v43
    dd 0xcf555090, 0x00030090, 0x04001602    ; 01c34: v_dual_lshrrev_b32 v2, 16, v3 :: v_dual_lshrrev_b32 v4, 16, v22
    dd 0xcf555090, 0x00010090, 0x06002205    ; 01c40: v_dual_lshrrev_b32 v5, 16, v1 :: v_dual_lshrrev_b32 v6, 16, v34
    dd 0xbf870192    ; 01c4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf552090, 0x00070081, 0x02400208    ; 01c50: v_dual_lshrrev_b32 v8, 16, v7 :: v_dual_bitop2_b32 v2, 1, v2 bitop3:0x40
    dd 0x36080881    ; 01c5c: v_and_b32_e32 v4, 1, v4
    dd 0xbf870213    ; 01c60: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360a0a81    ; 01c64: v_and_b32_e32 v5, 1, v5
    dd 0xcf552090, 0x00280081, 0x06400617    ; 01c68: v_dual_lshrrev_b32 v23, 16, v40 :: v_dual_bitop2_b32 v6, 1, v6 bitop3:0x40
    dd 0xbf870214    ; 01c74: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550002, 0x03fe0503, 0x00007fff    ; 01c78: v_add3_u32 v2, v3, v2, 0x7fff
    dd 0xd6550004, 0x03fe0916, 0x00007fff    ; 01c84: v_add3_u32 v4, v22, v4, 0x7fff
    dd 0xbf870214    ; 01c90: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550001, 0x03fe0b01, 0x00007fff    ; 01c94: v_add3_u32 v1, v1, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d22, 0x00007fff    ; 01ca0: v_add3_u32 v6, v34, v6, 0x7fff
    dd 0x36101081    ; 01cac: v_and_b32_e32 v8, 1, v8
    dd 0x360604ff, 0xffff0000    ; 01cb0: v_and_b32_e32 v3, 0xffff0000, v2
    dd 0x360408ff, 0xffff0000    ; 01cb8: v_and_b32_e32 v2, 0xffff0000, v4
    dd 0x360a02ff, 0xffff0000    ; 01cc0: v_and_b32_e32 v5, 0xffff0000, v1
    dd 0x36080cff, 0xffff0000    ; 01cc8: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0x36022e81    ; 01cd0: v_and_b32_e32 v1, 1, v23
    dd 0xd6550006, 0x03fe1107, 0x00007fff    ; 01cd4: v_add3_u32 v6, v7, v8, 0x7fff
    dd 0xd4140300, 0x02020503    ; 01ce0: v_cmp_gt_f32_e64 s0, |v3|, |v2|
    dd 0x32101290    ; 01ce8: v_lshrrev_b32_e32 v8, 16, v9
    dd 0xd4140301, 0x02020905    ; 01cec: v_cmp_gt_f32_e64 s1, |v5|, |v4|
    dd 0xd6550001, 0x03fe0328, 0x00007fff    ; 01cf4: v_add3_u32 v1, v40, v1, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 01d00: s_mov_b32 s2, 0xffff0000
    dd 0xbf8701a9    ; 01d08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf252102, 0x00030002, 0x07400622    ; 01d0c: v_dual_cndmask_b32 v34, v2, v3, s0 :: v_dual_bitop2_b32 v7, s2, v6 bitop3:0x40
    dd 0xcf549090, 0x00240104, 0x23010516    ; 01d18: v_dual_lshrrev_b32 v22, 16, v36 :: v_dual_cndmask_b32 v35, v4, v5, s1
    dd 0x360c02ff, 0xffff0000    ; 01d24: v_and_b32_e32 v6, 0xffff0000, v1
    dd 0x36021081    ; 01d2c: v_and_b32_e32 v1, 1, v8
    dd 0xd6100008, 0x02052100    ; 01d30: v_bfe_u32 v8, v0, 16, 1
    dd 0xbf870214    ; 01d38: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf212115, 0x00000081, 0x17401616    ; 01d3c: v_dual_mov_b32 v22, v21 :: v_dual_bitop2_b32 v23, 1, v22 bitop3:0x40
    dd 0xd4140300, 0x02020d07    ; 01d48: v_cmp_gt_f32_e64 s0, |v7|, |v6|
    dd 0xbf870214    ; 01d50: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550001, 0x03fe0309, 0x00007fff    ; 01d54: v_add3_u32 v1, v9, v1, 0x7fff
    dd 0xd6550000, 0x03fe1100, 0x00007fff    ; 01d60: v_add3_u32 v0, v0, v8, 0x7fff
    dd 0xbf870214    ; 01d6c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x03fe2f24, 0x00007fff    ; 01d70: v_add3_u32 v8, v36, v23, 0x7fff
    dd 0xcf209114, 0x00000106, 0x24000717    ; 01d7c: v_dual_mov_b32 v23, v20 :: v_dual_cndmask_b32 v36, v6, v7, s0
    dd 0xbe8000ff, 0xffff0000    ; 01d88: s_mov_b32 s0, 0xffff0000
    dd 0xbf870199    ; 01d90: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf212111, 0x00000000, 0x09400114    ; 01d94: v_dual_mov_b32 v20, v17 :: v_dual_bitop2_b32 v9, s0, v1 bitop3:0x40
    dd 0x361010ff, 0xffff0000    ; 01da0: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0xbf870233    ; 01da8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcc28400a, 0x0a021516    ; 01dac: v_pk_mul_f32 v[10:11], v[22:23], v[10:11] op_sel_hi:[1,0]
    dd 0xca100110, 0x1510011d    ; 01db4: v_dual_mov_b32 v21, v16 :: v_dual_mov_b32 v16, v29
    dd 0x7e22031c    ; 01dbc: v_mov_b32_e32 v17, v28
    dd 0xd4140300, 0x02021109    ; 01dc0: v_cmp_gt_f32_e64 s0, |v9|, |v8|
    dd 0xbf870214    ; 01dc8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc294016, 0x1a02250a    ; 01dcc: v_pk_add_f32 v[22:23], v[10:11], v[18:19]
    dd 0xcc28400c, 0x0a021914    ; 01dd4: v_pk_mul_f32 v[12:13], v[20:21], v[12:13] op_sel_hi:[1,0]
    dd 0xcc29420a, 0x5a02250a    ; 01ddc: v_pk_add_f32 v[10:11], v[10:11], v[18:19] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc284010, 0x0a023d10    ; 01de4: v_pk_mul_f32 v[16:17], v[16:17], v[30:31] op_sel_hi:[1,0]
    dd 0xbf870214    ; 01dec: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf255108, 0x00090090, 0x01001614    ; 01df0: v_dual_cndmask_b32 v20, v8, v9, s0 :: v_dual_lshrrev_b32 v1, 16, v22
    dd 0xcc294012, 0x1a021d0c    ; 01dfc: v_pk_add_f32 v[18:19], v[12:13], v[14:15]
    dd 0xbf870234    ; 01e04: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x32141690    ; 01e08: v_lshrrev_b32_e32 v10, 16, v11
    dd 0xcc29420c, 0x5a021d0c    ; 01e0c: v_pk_add_f32 v[12:13], v[12:13], v[14:15] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a023510    ; 01e14: v_pk_add_f32 v[14:15], v[16:17], v[26:27]
    dd 0xcf552090, 0x00120081, 0x0140010c    ; 01e1c: v_dual_lshrrev_b32 v12, 16, v18 :: v_dual_bitop2_b32 v1, 1, v1 bitop3:0x40
    dd 0xbf8701a3    ; 01e28: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf552090, 0x000d0081, 0x0a400a0f    ; 01e2c: v_dual_lshrrev_b32 v15, 16, v13 :: v_dual_bitop2_b32 v10, 1, v10 bitop3:0x40
    dd 0xcc294210, 0x5a023510    ; 01e38: v_pk_add_f32 v[16:17], v[16:17], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd6550001, 0x03fe0316, 0x00007fff    ; 01e40: v_add3_u32 v1, v22, v1, 0x7fff
    dd 0xbf870214    ; 01e4c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x36181881    ; 01e50: v_and_b32_e32 v12, 1, v12
    dd 0xd655000b, 0x03fe150b, 0x00007fff    ; 01e54: v_add3_u32 v11, v11, v10, 0x7fff
    dd 0xbf870214    ; 01e60: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf552090, 0x00110081, 0x0f400f10    ; 01e64: v_dual_lshrrev_b32 v16, 16, v17 :: v_dual_bitop2_b32 v15, 1, v15 bitop3:0x40
    dd 0x361402ff, 0xffff0000    ; 01e70: v_and_b32_e32 v10, 0xffff0000, v1
    dd 0xbf870214    ; 01e78: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550001, 0x03fe1912, 0x00007fff    ; 01e7c: v_add3_u32 v1, v18, v12, 0x7fff
    dd 0x361616ff, 0xffff0000    ; 01e88: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xbf870224    ; 01e90: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd655000d, 0x03fe1f0d, 0x00007fff    ; 01e94: v_add3_u32 v13, v13, v15, 0x7fff
    dd 0xcf552090, 0x000e0081, 0x1040100f    ; 01ea0: v_dual_lshrrev_b32 v15, 16, v14 :: v_dual_bitop2_b32 v16, 1, v16 bitop3:0x40
    dd 0x361802ff, 0xffff0000    ; 01eac: v_and_b32_e32 v12, 0xffff0000, v1
    dd 0xbf870214    ; 01eb4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4140300, 0x0202150b    ; 01eb8: v_cmp_gt_f32_e64 s0, |v11|, |v10|
    dd 0x361a1aff, 0xffff0000    ; 01ec0: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0xbf870224    ; 01ec8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x36021e81    ; 01ecc: v_and_b32_e32 v1, 1, v15
    dd 0xd655000f, 0x03fe2111, 0x00007fff    ; 01ed0: v_add3_u32 v15, v17, v16, 0x7fff
    dd 0xcf209119, 0x0000010a, 0x12000b10    ; 01edc: v_dual_mov_b32 v16, v25 :: v_dual_cndmask_b32 v18, v10, v11, s0
    dd 0xbf870214    ; 01ee8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4140300, 0x0202190d    ; 01eec: v_cmp_gt_f32_e64 s0, |v13|, |v12|
    dd 0xd6550001, 0x03fe030e, 0x00007fff    ; 01ef4: v_add3_u32 v1, v14, v1, 0x7fff
    dd 0xbe8100ff, 0xffff0000    ; 01f00: s_mov_b32 s1, 0xffff0000
    dd 0xbf870249    ; 01f08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf212118, 0x00000001, 0x0f400f11    ; 01f0c: v_dual_mov_b32 v17, v24 :: v_dual_bitop2_b32 v15, s1, v15 bitop3:0x40
    dd 0xd4140301, 0x02022522    ; 01f18: v_cmp_gt_f32_e64 s1, |v34|, |v18|
    dd 0xd5010013, 0x00021b0c    ; 01f20: v_cndmask_b32_e64 v19, v12, v13, s0
    dd 0x361c02ff, 0xffff0000    ; 01f28: v_and_b32_e32 v14, 0xffff0000, v1
    dd 0xcc284010, 0x1a024110    ; 01f30: v_pk_mul_f32 v[16:17], v[16:17], v[32:33]
    dd 0xbf870194    ; 01f38: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010012, 0x00064512    ; 01f3c: v_cndmask_b32_e64 v18, v18, v34, s1
    dd 0xd4140300, 0x02021d0f    ; 01f44: v_cmp_gt_f32_e64 s0, |v15|, |v14|
    dd 0xbf870193    ; 01f4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06022111    ; 01f50: v_add_f32_e32 v1, v17, v16
    dd 0xd4140301, 0x02024712    ; 01f54: v_cmp_gt_f32_e64 s1, |v18|, |v35|
    dd 0xbf870091    ; 01f5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf24910e, 0x000f0123, 0x11011210    ; 01f60: v_dual_cndmask_b32 v16, v14, v15, s0 :: v_dual_cndmask_b32 v17, v35, v18, s1
    dd 0xd4140300, 0x02022711    ; 01f6c: v_cmp_gt_f32_e64 s0, |v17|, |v19|
    dd 0xbf870091    ; 01f74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010011, 0x00022313    ; 01f78: v_cndmask_b32_e64 v17, v19, v17, s0
    dd 0xd4140300, 0x02024911    ; 01f80: v_cmp_gt_f32_e64 s0, |v17|, |v36|
    dd 0xbf870091    ; 01f88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010011, 0x00022324    ; 01f8c: v_cndmask_b32_e64 v17, v36, v17, s0
    dd 0xd4140300, 0x02022111    ; 01f94: v_cmp_gt_f32_e64 s0, |v17|, |v16|
    dd 0xbf870091    ; 01f9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010010, 0x00022310    ; 01fa0: v_cndmask_b32_e64 v16, v16, v17, s0
    dd 0xd4140300, 0x02022910    ; 01fa8: v_cmp_gt_f32_e64 s0, |v16|, |v20|
    dd 0xbf870001    ; 01fb0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010310, 0x00022114    ; 01fb4: v_cndmask_b32_e64 v16, |v20|, |v16|, s0
    dd 0x362200ff, 0xffff0000    ; 01fbc: v_and_b32_e32 v17, 0xffff0000, v0
    dd 0xd6100000, 0x02052101    ; 01fc4: v_bfe_u32 v0, v1, 16, 1
    dd 0xbf870091    ; 01fcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550000, 0x03fe0101, 0x00007fff    ; 01fd0: v_add3_u32 v0, v1, v0, 0x7fff
    dd 0x362400ff, 0xffff0000    ; 01fdc: v_and_b32_e32 v18, 0xffff0000, v0
    dd 0xbf870091    ; 01fe4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4140301, 0x02022511    ; 01fe8: v_cmp_gt_f32_e64 s1, |v17|, |v18|
    dd 0xd5010000, 0x00062312    ; 01ff0: v_cndmask_b32_e64 v0, v18, v17, s1
    dd 0xbf870091    ; 01ff8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4140201, 0x02020110    ; 01ffc: v_cmp_gt_f32_e64 s1, v16, |v0|
    dd 0xd5010100, 0x00062100    ; 02004: v_cndmask_b32_e64 v0, |v0|, v16, s1
    dd 0xbf880f9f    ; 0200c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0100004b    ; 02010: ds_bpermute_b32 v1, v75, v0
    dd 0xbe91007e    ; 02018: s_mov_b32 s17, exec_lo
    dd 0x7d98b61c    ; 0201c: v_cmpx_gt_u32_e32 s28, v91
    dd 0xbfa5fb37    ; 02020: s_cbranch_execz 64311
    dd 0xbfc60000    ; 02024: s_wait_dscnt 0x0
    dd 0xd4140000, 0x02020300    ; 02028: v_cmp_gt_f32_e64 s0, v0, v1
    dd 0xbf88ff83    ; 02030: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 02034: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010000, 0x00020101    ; 02038: v_cndmask_b32_e64 v0, v1, v0, s0
    dd 0x2c0000ff, 0x01c00000    ; 02040: v_max_num_f32_e32 v0, 0x1c00000, v0
    dd 0xbf870001    ; 02048: s_delay_alu instid0(VALU_DEP_1)
    dd 0x100000ff, 0x3e2aaaab    ; 0204c: v_mul_f32_e32 v0, 0x3e2aaaab, v0
    dd 0xbe8000ff, 0x007fffff    ; 02054: s_mov_b32 s0, 0x7fffff
    dd 0xbf870481    ; 0205c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552097, 0x00000000, 0x00400001    ; 02060: v_dual_lshrrev_b32 v1, 23, v0 :: v_dual_bitop2_b32 v0, s0, v0 bitop3:0x40
    dd 0xbf870091    ; 0206c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44d0000, 0x02020080    ; 02070: v_cmp_ne_u32_e64 s0, 0, v0
    dd 0xd5207c10, 0x00020280    ; 02078: v_add_co_ci_u32_e64 v16, null, 0, v1, s0
    dd 0xbf870091    ; 02080: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30002097    ; 02084: v_lshlrev_b32_e32 v0, 23, v16
    dd 0x4c2800ff, 0x7f000000    ; 02088: v_sub_nc_u32_e32 v20, 0x7f000000, v0
    dd 0xbf870001    ; 02090: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcc284002, 0x0a022902    ; 02094: v_pk_mul_f32 v[2:3], v[2:3], v[20:21] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a02290a    ; 0209c: v_pk_mul_f32 v[10:11], v[10:11], v[20:21] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a022904    ; 020a4: v_pk_mul_f32 v[4:5], v[4:5], v[20:21] op_sel_hi:[1,0]
    dd 0xcc284000, 0x0a02290c    ; 020ac: v_pk_mul_f32 v[0:1], v[12:13], v[20:21] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a022906    ; 020b4: v_pk_mul_f32 v[6:7], v[6:7], v[20:21] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02290e    ; 020bc: v_pk_mul_f32 v[12:13], v[14:15], v[20:21] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a022908    ; 020c4: v_pk_mul_f32 v[8:9], v[8:9], v[20:21] op_sel_hi:[1,0]
    dd 0xc8c62911, 0x11242912    ; 020cc: v_dual_mul_f32 v17, v17, v20 :: v_dual_mul_f32 v36, v18, v20
    dd 0x361c06ff, 0x7fffffff    ; 020d4: v_and_b32_e32 v14, 0x7fffffff, v3
    dd 0x362404ff, 0x7fffffff    ; 020dc: v_and_b32_e32 v18, 0x7fffffff, v2
    dd 0x362814ff, 0x7fffffff    ; 020e4: v_and_b32_e32 v20, 0x7fffffff, v10
    dd 0x362c16ff, 0x7fffffff    ; 020ec: v_and_b32_e32 v22, 0x7fffffff, v11
    dd 0x363008ff, 0x7fffffff    ; 020f4: v_and_b32_e32 v24, 0x7fffffff, v4
    dd 0x36340aff, 0x7fffffff    ; 020fc: v_and_b32_e32 v26, 0x7fffffff, v5
    dd 0x363802ff, 0x7fffffff    ; 02104: v_and_b32_e32 v28, 0x7fffffff, v1
    dd 0x363c00ff, 0x7fffffff    ; 0210c: v_and_b32_e32 v30, 0x7fffffff, v0
    dd 0x361e0eff, 0x7fffffff    ; 02114: v_and_b32_e32 v15, 0x7fffffff, v7
    dd 0x36260cff, 0x7fffffff    ; 0211c: v_and_b32_e32 v19, 0x7fffffff, v6
    dd 0x362a18ff, 0x7fffffff    ; 02124: v_and_b32_e32 v21, 0x7fffffff, v12
    dd 0x362e1aff, 0x7fffffff    ; 0212c: v_and_b32_e32 v23, 0x7fffffff, v13
    dd 0x363210ff, 0x7fffffff    ; 02134: v_and_b32_e32 v25, 0x7fffffff, v8
    dd 0xbe8000ff, 0x7fffffff    ; 0213c: s_mov_b32 s0, 0x7fffffff
    dd 0xbf870009    ; 02144: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf55209c, 0x00070000, 0x1b400907    ; 02148: v_dual_lshrrev_b32 v7, 28, v7 :: v_dual_bitop2_b32 v27, s0, v9 bitop3:0x40
    dd 0xcf55509c, 0x0003009c, 0x25000620    ; 02154: v_dual_lshrrev_b32 v32, 28, v3 :: v_dual_lshrrev_b32 v37, 28, v6
    dd 0xcf55509c, 0x0002009c, 0x27000d26    ; 02160: v_dual_lshrrev_b32 v38, 28, v2 :: v_dual_lshrrev_b32 v39, 28, v13
    dd 0xcf55509c, 0x000b009c, 0x29000c28    ; 0216c: v_dual_lshrrev_b32 v40, 28, v11 :: v_dual_lshrrev_b32 v41, 28, v12
    dd 0xcf55509c, 0x000a009c, 0x2b00092a    ; 02178: v_dual_lshrrev_b32 v42, 28, v10 :: v_dual_lshrrev_b32 v43, 28, v9
    dd 0xcf55509c, 0x0005009c, 0x2d00082c    ; 02184: v_dual_lshrrev_b32 v44, 28, v5 :: v_dual_lshrrev_b32 v45, 28, v8
    dd 0xbe8000ff, 0x7fffffff    ; 02190: s_mov_b32 s0, 0x7fffffff
    dd 0xbf8704b9    ; 02198: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf55209c, 0x00040000, 0x1d40112e    ; 0219c: v_dual_lshrrev_b32 v46, 28, v4 :: v_dual_bitop2_b32 v29, s0, v17 bitop3:0x40
    dd 0x3222229c    ; 021a8: v_lshrrev_b32_e32 v17, 28, v17
    dd 0xbe8000ff, 0x7fffffff    ; 021ac: s_mov_b32 s0, 0x7fffffff
    dd 0xcf55209c, 0x00010000, 0x1f402401    ; 021b4: v_dual_lshrrev_b32 v1, 28, v1 :: v_dual_bitop2_b32 v31, s0, v36 bitop3:0x40
    dd 0x325e2496    ; 021c0: v_lshrrev_b32_e32 v47, 22, v18
    dd 0xcf555096, 0x00160096, 0x31001430    ; 021c4: v_dual_lshrrev_b32 v48, 22, v22 :: v_dual_lshrrev_b32 v49, 22, v20
    dd 0xd44c0000, 0x02023cf2    ; 021d0: v_cmp_gt_u32_e64 s0, 1.0, v30
    dd 0xd44c0001, 0x020238f2    ; 021d8: v_cmp_gt_u32_e64 s1, 1.0, v28
    dd 0x32642696    ; 021e0: v_lshrrev_b32_e32 v50, 22, v19
    dd 0xcf555096, 0x00170096, 0x34001533    ; 021e4: v_dual_lshrrev_b32 v51, 22, v23 :: v_dual_lshrrev_b32 v52, 22, v21
    dd 0xcf555096, 0x000f0096, 0x36000e35    ; 021f0: v_dual_lshrrev_b32 v53, 22, v15 :: v_dual_lshrrev_b32 v54, 22, v14
    dd 0xcc294002, 0x0a01ff0e, 0x4a800000    ; 021fc: v_pk_add_f32 v[2:3], v[14:15], 0x4a800000 op_sel_hi:[1,0]
    dd 0xd44c0002, 0x02021ef2    ; 02208: v_cmp_gt_u32_e64 s2, 1.0, v15
    dd 0xd44c0003, 0x02021cf2    ; 02210: v_cmp_gt_u32_e64 s3, 1.0, v14
    dd 0x366e0e88    ; 02218: v_and_b32_e32 v55, 8, v7
    dd 0x36704088    ; 0221c: v_and_b32_e32 v56, 8, v32
    dd 0xcc294004, 0x0a01ff12, 0x4a800000    ; 02220: v_pk_add_f32 v[4:5], v[18:19], 0x4a800000 op_sel_hi:[1,0]
    dd 0xd44c0004, 0x020226f2    ; 0222c: v_cmp_gt_u32_e64 s4, 1.0, v19
    dd 0xd44c0005, 0x020224f2    ; 02234: v_cmp_gt_u32_e64 s5, 1.0, v18
    dd 0xcc294006, 0x0a01ff16, 0x4a800000    ; 0223c: v_pk_add_f32 v[6:7], v[22:23], 0x4a800000 op_sel_hi:[1,0]
    dd 0xd44c0006, 0x02022ef2    ; 02248: v_cmp_gt_u32_e64 s6, 1.0, v23
    dd 0xd44c0007, 0x02022cf2    ; 02250: v_cmp_gt_u32_e64 s7, 1.0, v22
    dd 0xcc294008, 0x0a01ff14, 0x4a800000    ; 02258: v_pk_add_f32 v[8:9], v[20:21], 0x4a800000 op_sel_hi:[1,0]
    dd 0xd44c0008, 0x02022af2    ; 02264: v_cmp_gt_u32_e64 s8, 1.0, v21
    dd 0xd44c0009, 0x020228f2    ; 0226c: v_cmp_gt_u32_e64 s9, 1.0, v20
    dd 0xcf555096, 0x001b0096, 0x3a001a39    ; 02274: v_dual_lshrrev_b32 v57, 22, v27 :: v_dual_lshrrev_b32 v58, 22, v26
    dd 0xcc29400a, 0x0a01ff1a, 0x4a800000    ; 02280: v_pk_add_f32 v[10:11], v[26:27], 0x4a800000 op_sel_hi:[1,0]
    dd 0xd44c000a, 0x020236f2    ; 0228c: v_cmp_gt_u32_e64 s10, 1.0, v27
    dd 0xd44c000b, 0x020234f2    ; 02294: v_cmp_gt_u32_e64 s11, 1.0, v26
    dd 0xcf555096, 0x00190096, 0x3c00183b    ; 0229c: v_dual_lshrrev_b32 v59, 22, v25 :: v_dual_lshrrev_b32 v60, 22, v24
    dd 0xcc29400c, 0x0a01ff18, 0x4a800000    ; 022a8: v_pk_add_f32 v[12:13], v[24:25], 0x4a800000 op_sel_hi:[1,0]
    dd 0xd44c000c, 0x020232f2    ; 022b4: v_cmp_gt_u32_e64 s12, 1.0, v25
    dd 0xd44c000d, 0x020230f2    ; 022bc: v_cmp_gt_u32_e64 s13, 1.0, v24
    dd 0xcf555096, 0x001d0096, 0x3e001c3d    ; 022c4: v_dual_lshrrev_b32 v61, 22, v29 :: v_dual_lshrrev_b32 v62, 22, v28
    dd 0xcc294020, 0x0a01ff1c, 0x4a800000    ; 022d0: v_pk_add_f32 v[32:33], v[28:29], 0x4a800000 op_sel_hi:[1,0]
    dd 0xd44c000e, 0x02023af2    ; 022dc: v_cmp_gt_u32_e64 s14, 1.0, v29
    dd 0xcf555096, 0x001f0096, 0x4c001e3f    ; 022e4: v_dual_lshrrev_b32 v63, 22, v31 :: v_dual_lshrrev_b32 v76, 22, v30
    dd 0xcc294022, 0x0a01ff1e, 0x4a800000    ; 022f0: v_pk_add_f32 v[34:35], v[30:31], 0x4a800000 op_sel_hi:[1,0]
    dd 0xd44c000f, 0x02023ef2    ; 022fc: v_cmp_gt_u32_e64 s15, 1.0, v31
    dd 0x366a6a81    ; 02304: v_and_b32_e32 v53, 1, v53
    dd 0xbe9500ff, 0xb5800000    ; 02308: s_mov_b32 s21, 0xb5800000
    dd 0xbf8704c9    ; 02310: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf412015, 0x00030081, 0x36403603    ; 02314: v_dual_add_nc_u32 v3, s21, v3 :: v_dual_bitop2_b32 v54, 1, v54 bitop3:0x40
    dd 0x4a0404ff, 0xb5800000    ; 02320: v_add_nc_u32_e32 v2, 0xb5800000, v2
    dd 0x36646481    ; 02328: v_and_b32_e32 v50, 1, v50
    dd 0xbe9500ff, 0xb5800000    ; 0232c: s_mov_b32 s21, 0xb5800000
    dd 0xcf412015, 0x00050081, 0x2f402f05    ; 02334: v_dual_add_nc_u32 v5, s21, v5 :: v_dual_bitop2_b32 v47, 1, v47 bitop3:0x40
    dd 0xbe9500ff, 0xb5800000    ; 02340: s_mov_b32 s21, 0xb5800000
    dd 0xbf8704a9    ; 02348: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412015, 0x00040081, 0x33403304    ; 0234c: v_dual_add_nc_u32 v4, s21, v4 :: v_dual_bitop2_b32 v51, 1, v51 bitop3:0x40
    dd 0xbe9500ff, 0xb5800000    ; 02358: s_mov_b32 s21, 0xb5800000
    dd 0xcf412015, 0x00070081, 0x30403007    ; 02360: v_dual_add_nc_u32 v7, s21, v7 :: v_dual_bitop2_b32 v48, 1, v48 bitop3:0x40
    dd 0xbe9500ff, 0xb5800000    ; 0236c: s_mov_b32 s21, 0xb5800000
    dd 0xbf8704b9    ; 02374: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412015, 0x00060081, 0x34403406    ; 02378: v_dual_add_nc_u32 v6, s21, v6 :: v_dual_bitop2_b32 v52, 1, v52 bitop3:0x40
    dd 0x36626281    ; 02384: v_and_b32_e32 v49, 1, v49
    dd 0xbe9500ff, 0xb5800000    ; 02388: s_mov_b32 s21, 0xb5800000
    dd 0xcf410015, 0x00090015, 0x08000809    ; 02390: v_dual_add_nc_u32 v9, s21, v9 :: v_dual_add_nc_u32 v8, s21, v8
    dd 0x36727281    ; 0239c: v_and_b32_e32 v57, 1, v57
    dd 0xbe9500ff, 0xb5800000    ; 023a0: s_mov_b32 s21, 0xb5800000
    dd 0xbf8704a9    ; 023a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412015, 0x000b0081, 0x3a403a0b    ; 023ac: v_dual_add_nc_u32 v11, s21, v11 :: v_dual_bitop2_b32 v58, 1, v58 bitop3:0x40
    dd 0xbe9500ff, 0xb5800000    ; 023b8: s_mov_b32 s21, 0xb5800000
    dd 0xcf412015, 0x000a0081, 0x3b403b0a    ; 023c0: v_dual_add_nc_u32 v10, s21, v10 :: v_dual_bitop2_b32 v59, 1, v59 bitop3:0x40
    dd 0xbe9500ff, 0xb5800000    ; 023cc: s_mov_b32 s21, 0xb5800000
    dd 0xbf8704a9    ; 023d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412015, 0x000d0081, 0x3c403c0d    ; 023d8: v_dual_add_nc_u32 v13, s21, v13 :: v_dual_bitop2_b32 v60, 1, v60 bitop3:0x40
    dd 0xbe9500ff, 0xb5800000    ; 023e4: s_mov_b32 s21, 0xb5800000
    dd 0xcf412015, 0x000c0081, 0x3d403d0c    ; 023ec: v_dual_add_nc_u32 v12, s21, v12 :: v_dual_bitop2_b32 v61, 1, v61 bitop3:0x40
    dd 0xbe9500ff, 0xb5800000    ; 023f8: s_mov_b32 s21, 0xb5800000
    dd 0xbf8704a9    ; 02400: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412015, 0x00210081, 0x3e403e21    ; 02404: v_dual_add_nc_u32 v33, s21, v33 :: v_dual_bitop2_b32 v62, 1, v62 bitop3:0x40
    dd 0xbe9500ff, 0xb5800000    ; 02410: s_mov_b32 s21, 0xb5800000
    dd 0xcf412015, 0x00200081, 0x3f403f20    ; 02418: v_dual_add_nc_u32 v32, s21, v32 :: v_dual_bitop2_b32 v63, 1, v63 bitop3:0x40
    dd 0xbe9500ff, 0xb5800000    ; 02424: s_mov_b32 s21, 0xb5800000
    dd 0xbf870009    ; 0242c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf412015, 0x00220081, 0x4c404c22    ; 02430: v_dual_add_nc_u32 v34, s21, v34 :: v_dual_bitop2_b32 v76, 1, v76 bitop3:0x40
    dd 0x4a4646ff, 0xb5800000    ; 0243c: v_add_nc_u32_e32 v35, 0xb5800000, v35
    dd 0xd655000f, 0x03fe6b0f, 0x001fffff    ; 02444: v_add3_u32 v15, v15, v53, 0x1fffff
    dd 0xd655000e, 0x03fe6d0e, 0x001fffff    ; 02450: v_add3_u32 v14, v14, v54, 0x1fffff
    dd 0xd6550013, 0x03fe6513, 0x001fffff    ; 0245c: v_add3_u32 v19, v19, v50, 0x1fffff
    dd 0xd6550012, 0x03fe5f12, 0x001fffff    ; 02468: v_add3_u32 v18, v18, v47, 0x1fffff
    dd 0xd6550017, 0x03fe6717, 0x001fffff    ; 02474: v_add3_u32 v23, v23, v51, 0x1fffff
    dd 0xd6550016, 0x03fe6116, 0x001fffff    ; 02480: v_add3_u32 v22, v22, v48, 0x1fffff
    dd 0xd6550015, 0x03fe6915, 0x001fffff    ; 0248c: v_add3_u32 v21, v21, v52, 0x1fffff
    dd 0xd6550014, 0x03fe6314, 0x001fffff    ; 02498: v_add3_u32 v20, v20, v49, 0x1fffff
    dd 0xd655001b, 0x03fe731b, 0x001fffff    ; 024a4: v_add3_u32 v27, v27, v57, 0x1fffff
    dd 0xd655001a, 0x03fe751a, 0x001fffff    ; 024b0: v_add3_u32 v26, v26, v58, 0x1fffff
    dd 0xd6550019, 0x03fe7719, 0x001fffff    ; 024bc: v_add3_u32 v25, v25, v59, 0x1fffff
    dd 0xd6550018, 0x03fe7918, 0x001fffff    ; 024c8: v_add3_u32 v24, v24, v60, 0x1fffff
    dd 0xd655001d, 0x03fe7b1d, 0x001fffff    ; 024d4: v_add3_u32 v29, v29, v61, 0x1fffff
    dd 0xd655001c, 0x03fe7d1c, 0x001fffff    ; 024e0: v_add3_u32 v28, v28, v62, 0x1fffff
    dd 0xd655001e, 0x03fe991e, 0x001fffff    ; 024ec: v_add3_u32 v30, v30, v76, 0x1fffff
    dd 0xd655001f, 0x03fe7f1f, 0x001fffff    ; 024f8: v_add3_u32 v31, v31, v63, 0x1fffff
    dd 0xcf555096, 0x000e0096, 0x0f000f0e    ; 02504: v_dual_lshrrev_b32 v14, 22, v14 :: v_dual_lshrrev_b32 v15, 22, v15
    dd 0xcf555096, 0x00120096, 0x13001312    ; 02510: v_dual_lshrrev_b32 v18, 22, v18 :: v_dual_lshrrev_b32 v19, 22, v19
    dd 0xcf555096, 0x00160096, 0x17001716    ; 0251c: v_dual_lshrrev_b32 v22, 22, v22 :: v_dual_lshrrev_b32 v23, 22, v23
    dd 0xcf555096, 0x00140096, 0x15001514    ; 02528: v_dual_lshrrev_b32 v20, 22, v20 :: v_dual_lshrrev_b32 v21, 22, v21
    dd 0xcf555096, 0x001a0096, 0x1b001b1a    ; 02534: v_dual_lshrrev_b32 v26, 22, v26 :: v_dual_lshrrev_b32 v27, 22, v27
    dd 0xcf555096, 0x00180096, 0x19001918    ; 02540: v_dual_lshrrev_b32 v24, 22, v24 :: v_dual_lshrrev_b32 v25, 22, v25
    dd 0xcf555096, 0x001c0096, 0x1d001d1c    ; 0254c: v_dual_lshrrev_b32 v28, 22, v28 :: v_dual_lshrrev_b32 v29, 22, v29
    dd 0xcf555096, 0x001f0096, 0x1e001e1f    ; 02558: v_dual_lshrrev_b32 v31, 22, v31 :: v_dual_lshrrev_b32 v30, 22, v30
    dd 0xbe9500ff, 0xffffff04    ; 02564: s_mov_b32 s21, 0xffffff04
    dd 0xbf8704a9    ; 0256c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf410015, 0x000f0015, 0x0e000e0f    ; 02570: v_dual_add_nc_u32 v15, s21, v15 :: v_dual_add_nc_u32 v14, s21, v14
    dd 0xbe9500ff, 0xffffff04    ; 0257c: s_mov_b32 s21, 0xffffff04
    dd 0xcf410015, 0x00130015, 0x12001213    ; 02584: v_dual_add_nc_u32 v19, s21, v19 :: v_dual_add_nc_u32 v18, s21, v18
    dd 0xbe9500ff, 0xffffff04    ; 02590: s_mov_b32 s21, 0xffffff04
    dd 0xbf8704a9    ; 02598: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf410015, 0x00170015, 0x16001617    ; 0259c: v_dual_add_nc_u32 v23, s21, v23 :: v_dual_add_nc_u32 v22, s21, v22
    dd 0xbe9500ff, 0xffffff04    ; 025a8: s_mov_b32 s21, 0xffffff04
    dd 0xcf410015, 0x00150015, 0x14001415    ; 025b0: v_dual_add_nc_u32 v21, s21, v21 :: v_dual_add_nc_u32 v20, s21, v20
    dd 0xbe9500ff, 0xffffff04    ; 025bc: s_mov_b32 s21, 0xffffff04
    dd 0xbf8704a9    ; 025c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf410015, 0x001b0015, 0x1a001a1b    ; 025c8: v_dual_add_nc_u32 v27, s21, v27 :: v_dual_add_nc_u32 v26, s21, v26
    dd 0xbe9500ff, 0xffffff04    ; 025d4: s_mov_b32 s21, 0xffffff04
    dd 0xcf410015, 0x00190015, 0x18001819    ; 025dc: v_dual_add_nc_u32 v25, s21, v25 :: v_dual_add_nc_u32 v24, s21, v24
    dd 0xbe9500ff, 0xffffff04    ; 025e8: s_mov_b32 s21, 0xffffff04
    dd 0xbf8704a9    ; 025f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf410015, 0x001d0015, 0x1c001c1d    ; 025f4: v_dual_add_nc_u32 v29, s21, v29 :: v_dual_add_nc_u32 v28, s21, v28
    dd 0xbe9500ff, 0xffffff04    ; 02600: s_mov_b32 s21, 0xffffff04
    dd 0xcf410015, 0x001e0015, 0x1f001f1e    ; 02608: v_dual_add_nc_u32 v30, s21, v30 :: v_dual_add_nc_u32 v31, s21, v31
    dd 0xcf24910e, 0x0302010f, 0x03020302    ; 02614: v_dual_cndmask_b32 v2, v14, v2, s3 :: v_dual_cndmask_b32 v3, v15, v3, s2
    dd 0xcf249112, 0x05040113, 0x05040504    ; 02620: v_dual_cndmask_b32 v4, v18, v4, s5 :: v_dual_cndmask_b32 v5, v19, v5, s4
    dd 0xcf249116, 0x07060117, 0x07060706    ; 0262c: v_dual_cndmask_b32 v6, v22, v6, s7 :: v_dual_cndmask_b32 v7, v23, v7, s6
    dd 0xcf249114, 0x09080115, 0x09080908    ; 02638: v_dual_cndmask_b32 v8, v20, v8, s9 :: v_dual_cndmask_b32 v9, v21, v9, s8
    dd 0xcf24911a, 0x0b0a011b, 0x0b0a0b0a    ; 02644: v_dual_cndmask_b32 v10, v26, v10, s11 :: v_dual_cndmask_b32 v11, v27, v11, s10
    dd 0xcf249118, 0x0d0c0119, 0x0d0c0d0c    ; 02650: v_dual_cndmask_b32 v12, v24, v12, s13 :: v_dual_cndmask_b32 v13, v25, v13, s12
    dd 0xcf24911c, 0x0120011d, 0x0f0e210e    ; 0265c: v_dual_cndmask_b32 v14, v28, v32, s1 :: v_dual_cndmask_b32 v15, v29, v33, s14
    dd 0xcf24911f, 0x0f23011e, 0x13002212    ; 02668: v_dual_cndmask_b32 v18, v31, v35, s15 :: v_dual_cndmask_b32 v19, v30, v34, s0
    dd 0x26060687    ; 02674: v_min_u32_e32 v3, 7, v3
    dd 0x26040487    ; 02678: v_min_u32_e32 v2, 7, v2
    dd 0x260a0a87    ; 0267c: v_min_u32_e32 v5, 7, v5
    dd 0x26080887    ; 02680: v_min_u32_e32 v4, 7, v4
    dd 0x260e0e87    ; 02684: v_min_u32_e32 v7, 7, v7
    dd 0x260c0c87    ; 02688: v_min_u32_e32 v6, 7, v6
    dd 0x26121287    ; 0268c: v_min_u32_e32 v9, 7, v9
    dd 0x26101087    ; 02690: v_min_u32_e32 v8, 7, v8
    dd 0x26161687    ; 02694: v_min_u32_e32 v11, 7, v11
    dd 0x26141487    ; 02698: v_min_u32_e32 v10, 7, v10
    dd 0x261a1a87    ; 0269c: v_min_u32_e32 v13, 7, v13
    dd 0x26181887    ; 026a0: v_min_u32_e32 v12, 7, v12
    dd 0x261e1e87    ; 026a4: v_min_u32_e32 v15, 7, v15
    dd 0x261c1c87    ; 026a8: v_min_u32_e32 v14, 7, v14
    dd 0x26262687    ; 026ac: v_min_u32_e32 v19, 7, v19
    dd 0x26242487    ; 026b0: v_min_u32_e32 v18, 7, v18
    dd 0xd6570005, 0x04151125    ; 026b4: v_and_or_b32 v5, v37, 8, v5
    dd 0xd6570004, 0x04111126    ; 026bc: v_and_or_b32 v4, v38, 8, v4
    dd 0xd6570007, 0x041d1127    ; 026c4: v_and_or_b32 v7, v39, 8, v7
    dd 0xd6570006, 0x04191128    ; 026cc: v_and_or_b32 v6, v40, 8, v6
    dd 0xd6570009, 0x04251129    ; 026d4: v_and_or_b32 v9, v41, 8, v9
    dd 0xd6570008, 0x0421112a    ; 026dc: v_and_or_b32 v8, v42, 8, v8
    dd 0xd657000b, 0x042d112b    ; 026e4: v_and_or_b32 v11, v43, 8, v11
    dd 0xd657000a, 0x0429112c    ; 026ec: v_and_or_b32 v10, v44, 8, v10
    dd 0xd657000d, 0x0435112d    ; 026f4: v_and_or_b32 v13, v45, 8, v13
    dd 0xd657000c, 0x0431112e    ; 026fc: v_and_or_b32 v12, v46, 8, v12
    dd 0xd657000f, 0x043d1111    ; 02704: v_and_or_b32 v15, v17, 8, v15
    dd 0xd6570001, 0x04391101    ; 0270c: v_and_or_b32 v1, v1, 8, v14
    dd 0xcf45109c, 0x0012009c, 0x1100130e    ; 02714: v_dual_lshlrev_b32 v14, 28, v18 :: v_dual_lshlrev_b32 v17, 28, v19
    dd 0xcf451084, 0x00050084, 0x04000405    ; 02720: v_dual_lshlrev_b32 v5, 4, v5 :: v_dual_lshlrev_b32 v4, 4, v4
    dd 0xcf45108c, 0x0009008c, 0x08000809    ; 0272c: v_dual_lshlrev_b32 v9, 12, v9 :: v_dual_lshlrev_b32 v8, 12, v8
    dd 0xcf451088, 0x00070088, 0x06000607    ; 02738: v_dual_lshlrev_b32 v7, 8, v7 :: v_dual_lshlrev_b32 v6, 8, v6
    dd 0xcf451094, 0x000d0094, 0x0c000c0d    ; 02744: v_dual_lshlrev_b32 v13, 20, v13 :: v_dual_lshlrev_b32 v12, 20, v12
    dd 0xcf451090, 0x000b0090, 0x0a000a0b    ; 02750: v_dual_lshlrev_b32 v11, 16, v11 :: v_dual_lshlrev_b32 v10, 16, v10
    dd 0xd657000e, 0x0439ff24, 0x80000000    ; 0275c: v_and_or_b32 v14, v36, 0x80000000, v14
    dd 0xd6570000, 0x0445ff00, 0x80000000    ; 02768: v_and_or_b32 v0, v0, 0x80000000, v17
    dd 0xcf451098, 0x000f0098, 0x0100010f    ; 02774: v_dual_lshlrev_b32 v15, 24, v15 :: v_dual_lshlrev_b32 v1, 24, v1
    dd 0xd6580003, 0x04160737    ; 02780: v_or3_b32 v3, v55, v3, v5
    dd 0xd6580002, 0x04120538    ; 02788: v_or3_b32 v2, v56, v2, v4
    dd 0xbf870112    ; 02790: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e0f09    ; 02794: v_or3_b32 v3, v9, v7, v3
    dd 0xd6580002, 0x040a0d08    ; 0279c: v_or3_b32 v2, v8, v6, v2
    dd 0xbf870112    ; 027a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e170d    ; 027a8: v_or3_b32 v3, v13, v11, v3
    dd 0xd6580002, 0x040a150c    ; 027b0: v_or3_b32 v2, v12, v10, v2
    dd 0xbf870112    ; 027b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e1f0e    ; 027bc: v_or3_b32 v3, v14, v15, v3
    dd 0xd6580000, 0x040a0300    ; 027c4: v_or3_b32 v0, v0, v1, v2
    dd 0xbf881f9f    ; 027cc: s_wait_alu depctr_va_vdst(1)
    dd 0xee06807c, 0x01800000, 0x00000054    ; 027d0: global_store_b32 v[84:85], v3, off
    dd 0xbf880f9f    ; 027dc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x00000000, 0xfffff854    ; 027e0: global_store_b32 v[84:85], v0, off offset:-8
    dd 0xbfc50000    ; 027ec: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 027f0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5f942    ; 027f4: s_cbranch_execz 63810
    dd 0xee06007c, 0x08000000, 0x00000052    ; 027f8: global_store_b8 v[82:83], v16, off
    dd 0xbfa0f93e    ; 02804: s_branch 63806
    dd 0xbfb60003    ; 02808: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0280c: s_endpgm
