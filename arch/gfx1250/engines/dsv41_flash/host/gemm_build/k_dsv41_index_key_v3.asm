; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; Index key projection. Records of k_dsv41_index_key.
; LDS 4224 B, kernarg 8 B, code 3632 B.
bits 64

    db 0x80, 0x10, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x08, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd0, 0x01, 0x00, 0x00
    db 0x10, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xf4102000, 0xf8000000    ; 00024: s_load_b64 s[0:1], s[0:1], 0x0 nv
    dd 0xbe830080    ; 0002c: s_mov_b32 s3, 0
    dd 0x8b028f72    ; 00030: s_and_b32 s2, ttmp6, 15
    dd 0x9304ff72, 0x0004000c    ; 00034: s_bfe_u32 s4, ttmp6, 0x4000c
    dd 0xb885199c    ; 0003c: s_getreg_b32 s5, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x81048104    ; 00040: s_add_co_i32 s4, s4, 1
    dd 0x7e1c0500    ; 00044: v_readfirstlane_b32 s14, v0
    dd 0x96040475    ; 00048: s_mul_i32 s4, ttmp9, s4
    dd 0xbf8704b9    ; 0004c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81020402    ; 00050: s_add_co_i32 s2, s2, s4
    dd 0xbf068005    ; 00054: s_cmp_eq_u32 s5, 0
    dd 0x98020275    ; 00058: s_cselect_b32 s2, ttmp9, s2
    dd 0x84828602    ; 0005c: s_lshl_b64 s[2:3], s[2:3], 6
    dd 0xbfc70000    ; 00060: s_wait_kmcnt 0x0
    dd 0xa9800200    ; 00064: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xf4002080, 0xf8000038    ; 00068: s_load_b64 s[2:3], s[0:1], 0x38
    dd 0xbfc70000    ; 00070: s_wait_kmcnt 0x0
    dd 0x8104c902    ; 00074: s_add_co_i32 s4, s2, -9
    dd 0xbf870009    ; 00078: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0ac804    ; 0007c: s_cmp_lt_u32 s4, -8
    dd 0xbfa20369    ; 00080: s_cbranch_scc1 873
    dd 0xbf850002    ; 00084: s_clause 0x2
    dd 0xf4004400, 0xf8000000    ; 00088: s_load_b128 s[16:19], s[0:1], 0x0
    dd 0xf4006100, 0xf8000010    ; 00090: s_load_b256 s[4:11], s[0:1], 0x10
    dd 0xf4002300, 0xf8000030    ; 00098: s_load_b64 s[12:13], s[0:1], 0x30
    dd 0x3602009f    ; 000a0: v_and_b32_e32 v1, 31, v0
    dd 0x3608008f    ; 000a4: v_and_b32_e32 v4, 15, v0
    dd 0xcf212080, 0x00000090, 0x0a40000d    ; 000a8: v_dual_mov_b32 v13, 0 :: v_dual_bitop2_b32 v10, 16, v0 bitop3:0x40
    dd 0xbfc50000    ; 000b4: s_wait_xcnt 0x0
    dd 0x8501850e    ; 000b8: s_lshr_b32 s1, s14, 5
    dd 0x7c980290    ; 000bc: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0xd656000b, 0x04110801    ; 000c0: v_lshl_or_b32 v11, s1, 4, v4
    dd 0xd44c0000, 0x02020802    ; 000c8: v_cmp_gt_u32_e64 s0, s2, v4
    dd 0x810ec102    ; 000d0: s_add_co_i32 s14, s2, -1
    dd 0xca22010d, 0x0302168a    ; 000d4: v_dual_mov_b32 v3, v13 :: v_dual_lshlrev_b32 v2, 10, v11
    dd 0xd5010004, 0x0002080e    ; 000dc: v_cndmask_b32_e64 v4, s14, v4, s0
    dd 0xbfc70000    ; 000e4: s_wait_kmcnt 0x0
    dd 0xbf870112    ; 000e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x50040412    ; 000ec: v_add_nc_u64_e32 v[2:3], s[18:19], v[2:3]
    dd 0x3018088a    ; 000f0: v_lshlrev_b32_e32 v12, 10, v4
    dd 0xbf8700a1    ; 000f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x50081810    ; 000f8: v_add_nc_u64_e32 v[4:5], s[16:17], v[12:13]
    dd 0x30181481    ; 000fc: v_lshlrev_b32_e32 v12, 1, v10
    dd 0x50081904    ; 00100: v_add_nc_u64_e32 v[4:5], v[4:5], v[12:13]
    dd 0x50041902    ; 00104: v_add_nc_u64_e32 v[2:3], v[2:3], v[12:13]
    dd 0xbf881f9f    ; 00108: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c07c, 0x00000012, 0x00001004    ; 0010c: global_load_b128 v[18:21], v[4:5], off offset:16
    dd 0xbf880f9f    ; 00118: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0011c: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x00001002    ; 00120: global_load_b128 v[26:29], v[2:3], off offset:16
    dd 0xee05c07c, 0x00000016, 0x00000002    ; 0012c: global_load_b128 v[22:25], v[2:3], off
    dd 0xee05c07c, 0x0000000e, 0x00000004    ; 00138: global_load_b128 v[14:17], v[4:5], off
    dd 0xbf850001    ; 00144: s_clause 0x1
    dd 0xee05c07c, 0x00000022, 0x00005002    ; 00148: global_load_b128 v[34:37], v[2:3], off offset:80
    dd 0xee05c07c, 0x0000001e, 0x00004002    ; 00154: global_load_b128 v[30:33], v[2:3], off offset:64
    dd 0xbf850001    ; 00160: s_clause 0x1
    dd 0xee05c07c, 0x0000002a, 0x00005004    ; 00164: global_load_b128 v[42:45], v[4:5], off offset:80
    dd 0xee05c07c, 0x00000026, 0x00004004    ; 00170: global_load_b128 v[38:41], v[4:5], off offset:64
    dd 0xbf850001    ; 0017c: s_clause 0x1
    dd 0xee05c07c, 0x00000032, 0x00009002    ; 00180: global_load_b128 v[50:53], v[2:3], off offset:144
    dd 0xee05c07c, 0x0000002e, 0x00008002    ; 0018c: global_load_b128 v[46:49], v[2:3], off offset:128
    dd 0xbf850001    ; 00198: s_clause 0x1
    dd 0xee05c07c, 0x0000003a, 0x00009004    ; 0019c: global_load_b128 v[58:61], v[4:5], off offset:144
    dd 0xee05c07c, 0x00000036, 0x00008004    ; 001a8: global_load_b128 v[54:57], v[4:5], off offset:128
    dd 0xbf850001    ; 001b4: s_clause 0x1
    dd 0xee05c07c, 0x00000042, 0x0000d002    ; 001b8: global_load_b128 v[66:69], v[2:3], off offset:208
    dd 0xee05c07c, 0x0000003e, 0x0000c002    ; 001c4: global_load_b128 v[62:65], v[2:3], off offset:192
    dd 0xbf850001    ; 001d0: s_clause 0x1
    dd 0xee05c07c, 0x0000004a, 0x0000d004    ; 001d4: global_load_b128 v[74:77], v[4:5], off offset:208
    dd 0xee05c07c, 0x00000046, 0x0000c004    ; 001e0: global_load_b128 v[70:73], v[4:5], off offset:192
    dd 0xbf850001    ; 001ec: s_clause 0x1
    dd 0xee05c07c, 0x00000052, 0x00011002    ; 001f0: global_load_b128 v[82:85], v[2:3], off offset:272
    dd 0xee05c07c, 0x0000004e, 0x00010002    ; 001fc: global_load_b128 v[78:81], v[2:3], off offset:256
    dd 0xbf850001    ; 00208: s_clause 0x1
    dd 0xee05c07c, 0x0000005a, 0x00011004    ; 0020c: global_load_b128 v[90:93], v[4:5], off offset:272
    dd 0xee05c07c, 0x00000056, 0x00010004    ; 00218: global_load_b128 v[86:89], v[4:5], off offset:256
    dd 0xbf850001    ; 00224: s_clause 0x1
    dd 0xee05c07c, 0x00000062, 0x00015002    ; 00228: global_load_b128 v[98:101], v[2:3], off offset:336
    dd 0xee05c07c, 0x0000005e, 0x00014002    ; 00234: global_load_b128 v[94:97], v[2:3], off offset:320
    dd 0xbf850001    ; 00240: s_clause 0x1
    dd 0xee05c07c, 0x0000006a, 0x00015004    ; 00244: global_load_b128 v[106:109], v[4:5], off offset:336
    dd 0xee05c07c, 0x00000066, 0x00014004    ; 00250: global_load_b128 v[102:105], v[4:5], off offset:320
    dd 0xbf850001    ; 0025c: s_clause 0x1
    dd 0xee05c07c, 0x00000072, 0x00019002    ; 00260: global_load_b128 v[114:117], v[2:3], off offset:400
    dd 0xee05c07c, 0x0000006e, 0x00018002    ; 0026c: global_load_b128 v[110:113], v[2:3], off offset:384
    dd 0xbf850001    ; 00278: s_clause 0x1
    dd 0xee05c07c, 0x0000007a, 0x00019004    ; 0027c: global_load_b128 v[122:125], v[4:5], off offset:400
    dd 0xee05c07c, 0x00000076, 0x00018004    ; 00288: global_load_b128 v[118:121], v[4:5], off offset:384
    dd 0xbf850001    ; 00294: s_clause 0x1
    dd 0xee05c07c, 0x00000082, 0x0001d002    ; 00298: global_load_b128 v[130:133], v[2:3], off offset:464
    dd 0xee05c07c, 0x0000007e, 0x0001c002    ; 002a4: global_load_b128 v[126:129], v[2:3], off offset:448
    dd 0xbf850001    ; 002b0: s_clause 0x1
    dd 0xee05c07c, 0x0000008a, 0x0001d004    ; 002b4: global_load_b128 v[138:141], v[4:5], off offset:464
    dd 0xee05c07c, 0x00000086, 0x0001c004    ; 002c0: global_load_b128 v[134:137], v[4:5], off offset:448
    dd 0xbf850001    ; 002cc: s_clause 0x1
    dd 0xee05c07c, 0x00000092, 0x00021002    ; 002d0: global_load_b128 v[146:149], v[2:3], off offset:528
    dd 0xee05c07c, 0x0000008e, 0x00020002    ; 002dc: global_load_b128 v[142:145], v[2:3], off offset:512
    dd 0xbf850001    ; 002e8: s_clause 0x1
    dd 0xee05c07c, 0x0000009a, 0x00021004    ; 002ec: global_load_b128 v[154:157], v[4:5], off offset:528
    dd 0xee05c07c, 0x00000096, 0x00020004    ; 002f8: global_load_b128 v[150:153], v[4:5], off offset:512
    dd 0xbf850001    ; 00304: s_clause 0x1
    dd 0xee05c07c, 0x000000a2, 0x00025002    ; 00308: global_load_b128 v[162:165], v[2:3], off offset:592
    dd 0xee05c07c, 0x0000009e, 0x00024002    ; 00314: global_load_b128 v[158:161], v[2:3], off offset:576
    dd 0xbf850001    ; 00320: s_clause 0x1
    dd 0xee05c07c, 0x000000aa, 0x00025004    ; 00324: global_load_b128 v[170:173], v[4:5], off offset:592
    dd 0xee05c07c, 0x000000a6, 0x00024004    ; 00330: global_load_b128 v[166:169], v[4:5], off offset:576
    dd 0xbf850001    ; 0033c: s_clause 0x1
    dd 0xee05c07c, 0x000000b2, 0x00029002    ; 00340: global_load_b128 v[178:181], v[2:3], off offset:656
    dd 0xee05c07c, 0x000000ae, 0x00028002    ; 0034c: global_load_b128 v[174:177], v[2:3], off offset:640
    dd 0xbf850001    ; 00358: s_clause 0x1
    dd 0xee05c07c, 0x000000ba, 0x00029004    ; 0035c: global_load_b128 v[186:189], v[4:5], off offset:656
    dd 0xee05c07c, 0x000000b6, 0x00028004    ; 00368: global_load_b128 v[182:185], v[4:5], off offset:640
    dd 0xbf850001    ; 00374: s_clause 0x1
    dd 0xee05c07c, 0x000000c2, 0x0002d002    ; 00378: global_load_b128 v[194:197], v[2:3], off offset:720
    dd 0xee05c07c, 0x000000be, 0x0002c002    ; 00384: global_load_b128 v[190:193], v[2:3], off offset:704
    dd 0xbf850001    ; 00390: s_clause 0x1
    dd 0xee05c07c, 0x000000ca, 0x0002d004    ; 00394: global_load_b128 v[202:205], v[4:5], off offset:720
    dd 0xee05c07c, 0x000000c6, 0x0002c004    ; 003a0: global_load_b128 v[198:201], v[4:5], off offset:704
    dd 0xbf850001    ; 003ac: s_clause 0x1
    dd 0xee05c07c, 0x000000d2, 0x00031002    ; 003b0: global_load_b128 v[210:213], v[2:3], off offset:784
    dd 0xee05c07c, 0x000000ce, 0x00030002    ; 003bc: global_load_b128 v[206:209], v[2:3], off offset:768
    dd 0xbf850001    ; 003c8: s_clause 0x1
    dd 0xee05c07c, 0x000000da, 0x00031004    ; 003cc: global_load_b128 v[218:221], v[4:5], off offset:784
    dd 0xee05c07c, 0x000000d6, 0x00030004    ; 003d8: global_load_b128 v[214:217], v[4:5], off offset:768
    dd 0xbf850001    ; 003e4: s_clause 0x1
    dd 0xee05c07c, 0x000000e2, 0x00035002    ; 003e8: global_load_b128 v[226:229], v[2:3], off offset:848
    dd 0xee05c07c, 0x000000de, 0x00034002    ; 003f4: global_load_b128 v[222:225], v[2:3], off offset:832
    dd 0xbf850001    ; 00400: s_clause 0x1
    dd 0xee05c07c, 0x000000ea, 0x00035004    ; 00404: global_load_b128 v[234:237], v[4:5], off offset:848
    dd 0xee05c07c, 0x000000e6, 0x00034004    ; 00410: global_load_b128 v[230:233], v[4:5], off offset:832
    dd 0xbf850001    ; 0041c: s_clause 0x1
    dd 0xee05c07c, 0x000000f2, 0x00039002    ; 00420: global_load_b128 v[242:245], v[2:3], off offset:912
    dd 0xee05c07c, 0x000000ee, 0x00038002    ; 0042c: global_load_b128 v[238:241], v[2:3], off offset:896
    dd 0xbf850001    ; 00438: s_clause 0x1
    dd 0xee05c07c, 0x000000fa, 0x00039004    ; 0043c: global_load_b128 v[250:253], v[4:5], off offset:912
    dd 0xee05c07c, 0x000000f6, 0x00038004    ; 00448: global_load_b128 v[246:249], v[4:5], off offset:896
    dd 0xbf860040    ; 00454: s_set_vgpr_msb 64
    dd 0xbf850002    ; 00458: s_clause 0x2
    dd 0xee05c07c, 0x00000002, 0x0003d002    ; 0045c: global_load_b128 v[2:5] /*v[258:261]*/, v[2:3], off offset:976
    dd 0xbf864000    ; 00468: s_set_vgpr_msb 0x4000
    dd 0xee05c07c, 0x000000fe, 0x0003c002    ; 0046c: global_load_b128 v[254:257], v[2:3], off offset:960
    dd 0xbf860040    ; 00478: s_set_vgpr_msb 64
    dd 0xbf850001    ; 0047c: s_clause 0x1
    dd 0xee05c07c, 0x0000000a, 0x0003d004    ; 00480: global_load_b128 v[10:13] /*v[266:269]*/, v[4:5], off offset:976
    dd 0xee05c07c, 0x00000006, 0x0003c004    ; 0048c: global_load_b128 v[6:9] /*v[262:265]*/, v[4:5], off offset:960
    dd 0xbfc0003c    ; 00498: s_wait_loadcnt 0x3c
    dd 0xbfc50000    ; 0049c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 004a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf864000    ; 004a4: s_set_vgpr_msb 0x4000
    dd 0xcc620002, 0x1a022d0e    ; 004a8: v_wmma_f32_16x16x32_bf16 v[2:9], v[14:21], v[22:29], 0
    dd 0xbfc00038    ; 004b0: s_wait_loadcnt 0x38
    dd 0xbf8702a5    ; 004b4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a3d26    ; 004b8: v_wmma_f32_16x16x32_bf16 v[2:9], v[38:45], v[30:37], v[2:9]
    dd 0xbfc00034    ; 004c0: s_wait_loadcnt 0x34
    dd 0xcc620002, 0x1c0a5d36    ; 004c4: v_wmma_f32_16x16x32_bf16 v[2:9], v[54:61], v[46:53], v[2:9]
    dd 0xbfc00030    ; 004cc: s_wait_loadcnt 0x30
    dd 0xbf8702a5    ; 004d0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a7d46    ; 004d4: v_wmma_f32_16x16x32_bf16 v[2:9], v[70:77], v[62:69], v[2:9]
    dd 0xbfc0002c    ; 004dc: s_wait_loadcnt 0x2c
    dd 0xcc620002, 0x1c0a9d56    ; 004e0: v_wmma_f32_16x16x32_bf16 v[2:9], v[86:93], v[78:85], v[2:9]
    dd 0xbfc00028    ; 004e8: s_wait_loadcnt 0x28
    dd 0xbf8702a5    ; 004ec: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0abd66    ; 004f0: v_wmma_f32_16x16x32_bf16 v[2:9], v[102:109], v[94:101], v[2:9]
    dd 0xbfc00024    ; 004f8: s_wait_loadcnt 0x24
    dd 0xcc620002, 0x1c0add76    ; 004fc: v_wmma_f32_16x16x32_bf16 v[2:9], v[118:125], v[110:117], v[2:9]
    dd 0xbfc00020    ; 00504: s_wait_loadcnt 0x20
    dd 0xbf8702a5    ; 00508: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0afd86    ; 0050c: v_wmma_f32_16x16x32_bf16 v[2:9], v[134:141], v[126:133], v[2:9]
    dd 0xbfc0001c    ; 00514: s_wait_loadcnt 0x1c
    dd 0xcc620002, 0x1c0b1d96    ; 00518: v_wmma_f32_16x16x32_bf16 v[2:9], v[150:157], v[142:149], v[2:9]
    dd 0xbfc00018    ; 00520: s_wait_loadcnt 0x18
    dd 0xbf8702a5    ; 00524: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0b3da6    ; 00528: v_wmma_f32_16x16x32_bf16 v[2:9], v[166:173], v[158:165], v[2:9]
    dd 0xbfc00014    ; 00530: s_wait_loadcnt 0x14
    dd 0xcc620002, 0x1c0b5db6    ; 00534: v_wmma_f32_16x16x32_bf16 v[2:9], v[182:189], v[174:181], v[2:9]
    dd 0xbfc00010    ; 0053c: s_wait_loadcnt 0x10
    dd 0xbf8702a5    ; 00540: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0b7dc6    ; 00544: v_wmma_f32_16x16x32_bf16 v[2:9], v[198:205], v[190:197], v[2:9]
    dd 0xbfc0000c    ; 0054c: s_wait_loadcnt 0xc
    dd 0xcc620002, 0x1c0b9dd6    ; 00550: v_wmma_f32_16x16x32_bf16 v[2:9], v[214:221], v[206:213], v[2:9]
    dd 0xbfc00008    ; 00558: s_wait_loadcnt 0x8
    dd 0xbf8702a5    ; 0055c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0bbde6    ; 00560: v_wmma_f32_16x16x32_bf16 v[2:9], v[230:237], v[222:229], v[2:9]
    dd 0xbfc00004    ; 00568: s_wait_loadcnt 0x4
    dd 0xcc620002, 0x1c0bddf6    ; 0056c: v_wmma_f32_16x16x32_bf16 v[2:9], v[246:253], v[238:245], v[2:9]
    dd 0xbf860001    ; 00574: s_set_vgpr_msb 1
    dd 0xbfc00000    ; 00578: s_wait_loadcnt 0x0
    dd 0xbf870005    ; 0057c: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0bfd06    ; 00580: v_wmma_f32_16x16x32_bf16 v[2:9], v[6:13] /*v[262:269]*/, v[254:261], v[2:9]
    dd 0xbe80206a    ; 00588: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbf860100    ; 0058c: s_set_vgpr_msb 0x100
    dd 0xbfa50017    ; 00590: s_cbranch_execz 23
    dd 0x30161682    ; 00594: v_lshlrev_b32_e32 v11, 2, v11
    dd 0xbf880f9f    ; 00598: s_wait_alu depctr_va_vdst(0)
    dd 0xd8388400, 0x0003020b    ; 0059c: ds_store_2addr_b32 v11, v2, v3 offset1:132
    dd 0xbf88ff83    ; 005a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 005a8: v_nop
    dd 0x7e000000    ; 005ac: v_nop
    dd 0x7e000000    ; 005b0: v_nop
    dd 0x4a0416ff, 0x00000400    ; 005b4: v_add_nc_u32_e32 v2, 0x400, v11
    dd 0x4a0616ff, 0x00000800    ; 005bc: v_add_nc_u32_e32 v3, 0x800, v11
    dd 0x4a1616ff, 0x00000c00    ; 005c4: v_add_nc_u32_e32 v11, 0xc00, v11
    dd 0xbf882f9f    ; 005cc: s_wait_alu depctr_va_vdst(2)
    dd 0xd8388c08, 0x00050402    ; 005d0: ds_store_2addr_b32 v2, v4, v5 offset0:8 offset1:140
    dd 0xbf881f9f    ; 005d8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8389410, 0x00070603    ; 005dc: ds_store_2addr_b32 v3, v6, v7 offset0:16 offset1:148
    dd 0xbf880f9f    ; 005e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8389c18, 0x0009080b    ; 005e8: ds_store_2addr_b32 v11, v8, v9 offset0:24 offset1:156
    dd 0x8c7e007e    ; 005f0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf0a0201    ; 005f4: s_cmp_lt_u32 s1, s2
    dd 0x980080c1    ; 005f8: s_cselect_b32 s0, -1, 0
    dd 0xbf090201    ; 005fc: s_cmp_ge_u32 s1, s2
    dd 0xbfa20027    ; 00600: s_cbranch_scc1 39
    dd 0xbf880f8b    ; 00604: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(2)
    dd 0xee050004, 0x00010002, 0x00000001    ; 00608: global_load_b32 v2, v1, s[4:5] scale_offset
    dd 0xbf88ff83    ; 00614: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee050004, 0x00010003, 0x00008001    ; 00618: global_load_b32 v3, v1, s[4:5] offset:128 scale_offset
    dd 0xbfc50000    ; 00624: s_wait_xcnt 0x0
    dd 0xf4000104, 0x03000000    ; 00628: s_load_b32 s4, s[8:9], s1 offset:0x0 scale_offset
    dd 0xbfc50000    ; 00630: s_wait_xcnt 0x0
    dd 0x84088801    ; 00634: s_lshl_b32 s8, s1, 8
    dd 0xbe890080    ; 00638: s_mov_b32 s9, 0
    dd 0xbf870009    ; 0063c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860806    ; 00640: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xee054006, 0x00010008, 0x00000001    ; 00644: global_load_b64 v[8:9], v1, s[6:7] scale_offset
    dd 0xbe8200ff, 0xffff0000    ; 00650: s_mov_b32 s2, 0xffff0000
    dd 0xbfc00002    ; 00658: s_wait_loadcnt 0x2
    dd 0x7e000000    ; 0065c: v_nop
    dd 0x7e000000    ; 00660: v_nop
    dd 0x7e000000    ; 00664: v_nop
    dd 0x7e000000    ; 00668: v_nop
    dd 0xcf452090, 0x00020002, 0x05400204    ; 0066c: v_dual_lshlrev_b32 v4, 16, v2 :: v_dual_bitop2_b32 v5, s2, v2 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 00678: s_mov_b32 s2, 0xffff0000
    dd 0xbfc00001    ; 00680: s_wait_loadcnt 0x1
    dd 0xcf452090, 0x00030002, 0x07400306    ; 00684: v_dual_lshlrev_b32 v6, 16, v3 :: v_dual_bitop2_b32 v7, s2, v3 bitop3:0x40
    dd 0xbfc00000    ; 00690: s_wait_loadcnt 0x0
    dd 0xca100109, 0x02020108    ; 00694: v_dual_mov_b32 v2, v9 :: v_dual_mov_b32 v3, v8
    dd 0xbfa0000c    ; 0069c: s_branch 12
    dd 0xbf88ff87    ; 006a0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x7e000000    ; 006a4: v_nop
    dd 0x7e000000    ; 006a8: v_nop
    dd 0x7e000000    ; 006ac: v_nop
    dd 0x7e000000    ; 006b0: v_nop
    dd 0xca100080, 0x05060080    ; 006b4: v_dual_mov_b32 v5, 0 :: v_dual_mov_b32 v6, 0
    dd 0xca100080, 0x07020080    ; 006bc: v_dual_mov_b32 v7, 0 :: v_dual_mov_b32 v2, 0
    dd 0xca100080, 0x03040080    ; 006c4: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v4, 0
    dd 0xbe840003    ; 006cc: s_mov_b32 s4, s3
    dd 0xbfc60000    ; 006d0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 006d4: s_barrier_signal -1
    dd 0xbfc70000    ; 006d8: s_wait_kmcnt 0x0
    dd 0xbf0a0304    ; 006dc: s_cmp_lt_u32 s4, s3
    dd 0x980280c1    ; 006e0: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 006e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000200    ; 006e8: s_and_b32 s0, s0, s2
    dd 0x8b007e00    ; 006ec: s_and_b32 s0, s0, exec_lo
    dd 0xbf94ffff    ; 006f0: s_barrier_wait 0xffff
    dd 0xbfa101cc    ; 006f4: s_cbranch_scc0 460
    dd 0xbf88ff83    ; 006f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452083, 0x00010087, 0x09400008    ; 006fc: v_dual_lshlrev_b32 v8, 3, v1 :: v_dual_bitop2_b32 v9, 7, v0 bitop3:0x40
    dd 0xbe850080    ; 00708: s_mov_b32 s5, 0
    dd 0xbe8600ff, 0x76543210    ; 0070c: s_mov_b32 s6, 0x76543210
    dd 0xbf870111    ; 00714: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd635000b, 0x0421fe01, 0x00000210    ; 00718: v_mad_u32 v11, s1, 0x210, v8
    dd 0x7c941280    ; 00724: v_cmp_eq_u32_e32 vcc_lo, 0, v9
    dd 0xbf880f9f    ; 00728: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0100, 0x0800000b    ; 0072c: ds_load_2addr_b32 v[8:9], v11 offset1:1
    dd 0xd8dc4140, 0x0e00000b    ; 00734: ds_load_2addr_b32 v[14:15], v11 offset0:64 offset1:65
    dd 0xbfc60000    ; 0073c: s_wait_dscnt 0x0
    dd 0xcf555090, 0x00090090, 0x0c000f0b    ; 00740: v_dual_lshrrev_b32 v11, 16, v9 :: v_dual_lshrrev_b32 v12, 16, v15
    dd 0xcf555090, 0x000e0090, 0x11000810    ; 0074c: v_dual_lshrrev_b32 v16, 16, v14 :: v_dual_lshrrev_b32 v17, 16, v8
    dd 0xbf88ff83    ; 00758: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870192    ; 0075c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36161681    ; 00760: v_and_b32_e32 v11, 1, v11
    dd 0x36181881    ; 00764: v_and_b32_e32 v12, 1, v12
    dd 0xbf870223    ; 00768: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x36202081    ; 0076c: v_and_b32_e32 v16, 1, v16
    dd 0x36222281    ; 00770: v_and_b32_e32 v17, 1, v17
    dd 0xd6550009, 0x03fe1709, 0x00007fff    ; 00774: v_add3_u32 v9, v9, v11, 0x7fff
    dd 0xbf870214    ; 00780: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd655000b, 0x03fe190f, 0x00007fff    ; 00784: v_add3_u32 v11, v15, v12, 0x7fff
    dd 0xd655000c, 0x03fe210e, 0x00007fff    ; 00790: v_add3_u32 v12, v14, v16, 0x7fff
    dd 0xbf870214    ; 0079c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x03fe2308, 0x00007fff    ; 007a0: v_add3_u32 v8, v8, v17, 0x7fff
    dd 0x361212ff, 0xffff0000    ; 007ac: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0xbf870214    ; 007b4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x361e16ff, 0xffff0000    ; 007b8: v_and_b32_e32 v15, 0xffff0000, v11
    dd 0x361c18ff, 0xffff0000    ; 007c0: v_and_b32_e32 v14, 0xffff0000, v12
    dd 0xbf870114    ; 007c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x361010ff, 0xffff0000    ; 007cc: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0xcc284010, 0x1a021d0e    ; 007d4: v_pk_mul_f32 v[16:17], v[14:15], v[14:15]
    dd 0xbf870092    ; 007dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc284012, 0x1a021108    ; 007e0: v_pk_mul_f32 v[18:19], v[8:9], v[8:9]
    dd 0x06162712    ; 007e8: v_add_f32_e32 v11, v18, v19
    dd 0xbf870091    ; 007ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0616210b    ; 007f0: v_add_f32_e32 v11, v11, v16
    dd 0x0616230b    ; 007f4: v_add_f32_e32 v11, v11, v17
    dd 0xbf870091    ; 007f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e1802fa, 0xff01610b    ; 007fc: v_mov_b32_dpp v12, v11 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x0616190b    ; 00804: v_add_f32_e32 v11, v11, v12
    dd 0xbf870091    ; 00808: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e1802fa, 0xff01620b    ; 0080c: v_mov_b32_dpp v12, v11 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x0616190b    ; 00814: v_add_f32_e32 v11, v11, v12
    dd 0xbf870091    ; 00818: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e1802fa, 0xff01640b    ; 0081c: v_mov_b32_dpp v12, v11 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x0616190b    ; 00824: v_add_f32_e32 v11, v11, v12
    dd 0xbf870091    ; 00828: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e1802fa, 0xff01680b    ; 0082c: v_mov_b32_dpp v12, v11 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x0616190b    ; 00834: v_add_f32_e32 v11, v11, v12
    dd 0xbf870091    ; 00838: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e18030b    ; 0083c: v_mov_b32_e32 v12, v11
    dd 0xd65c000c, 0x03fc0d0c, 0xfedcba98    ; 00840: v_permlanex16_b32 v12, v12, s6, 0xfedcba98
    dd 0xbf870091    ; 0084c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0616190b    ; 00850: v_add_f32_e32 v11, v11, v12
    dd 0x101616ff, 0x3c000000    ; 00854: v_mul_f32_e32 v11, 0x3c000000, v11
    dd 0xbf870091    ; 0085c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061616ff, 0x1e3ce508    ; 00860: v_add_f32_e32 v11, 0x1e3ce508, v11
    dd 0x7e185d0b    ; 00868: v_rsq_f32_e32 v12, v11
    dd 0x7e000000    ; 0086c: v_nop
    dd 0xbf870125    ; 00870: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc284008, 0x1202110c    ; 00874: v_pk_mul_f32 v[8:9], v[12:13], v[8:9] op_sel_hi:[0,1]
    dd 0xcc28400e, 0x12021d0c    ; 0087c: v_pk_mul_f32 v[14:15], v[12:13], v[14:15] op_sel_hi:[0,1]
    dd 0xcc284004, 0x1a021104    ; 00884: v_pk_mul_f32 v[4:5], v[4:5], v[8:9]
    dd 0xbf870112    ; 0088c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284006, 0x1a021d06    ; 00890: v_pk_mul_f32 v[6:7], v[6:7], v[14:15]
    dd 0xcf555090, 0x00050090, 0x09000408    ; 00898: v_dual_lshrrev_b32 v8, 16, v5 :: v_dual_lshrrev_b32 v9, 16, v4
    dd 0xbf870112    ; 008a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf555090, 0x00070090, 0x0c00060b    ; 008a8: v_dual_lshrrev_b32 v11, 16, v7 :: v_dual_lshrrev_b32 v12, 16, v6
    dd 0x36101081    ; 008b4: v_and_b32_e32 v8, 1, v8
    dd 0xbf870193    ; 008b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36121281    ; 008bc: v_and_b32_e32 v9, 1, v9
    dd 0x36161681    ; 008c0: v_and_b32_e32 v11, 1, v11
    dd 0xbf870214    ; 008c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x36181881    ; 008c8: v_and_b32_e32 v12, 1, v12
    dd 0xd6550005, 0x03fe1105, 0x00007fff    ; 008cc: v_add3_u32 v5, v5, v8, 0x7fff
    dd 0xbf870214    ; 008d8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x03fe1304, 0x00007fff    ; 008dc: v_add3_u32 v8, v4, v9, 0x7fff
    dd 0xd6550007, 0x03fe1707, 0x00007fff    ; 008e8: v_add3_u32 v7, v7, v11, 0x7fff
    dd 0xbf870214    ; 008f4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550006, 0x03fe1906, 0x00007fff    ; 008f8: v_add3_u32 v6, v6, v12, 0x7fff
    dd 0x36080aff, 0xffff0000    ; 00904: v_and_b32_e32 v4, 0xffff0000, v5
    dd 0xbf870214    ; 0090c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x361010ff, 0xffff0000    ; 00910: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x360e0eff, 0xffff0000    ; 00918: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0xbf870194    ; 00920: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x360c0cff, 0xffff0000    ; 00924: v_and_b32_e32 v6, 0xffff0000, v6
    dd 0xd4140300, 0x02020908    ; 0092c: v_cmp_gt_f32_e64 s0, |v8|, |v4|
    dd 0xbf870122    ; 00934: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf0c3102, 0x00070103, 0x09000605    ; 00938: v_dual_mul_f32 v5, v2, v7 :: v_dual_mul_f32 v9, v3, v6
    dd 0xcc284002, 0x1a020d02    ; 00944: v_pk_mul_f32 v[2:3], v[2:3], v[6:7]
    dd 0xcf245104, 0x00080109, 0x05000506    ; 0094c: v_dual_cndmask_b32 v6, v4, v8, s0 :: v_dual_sub_f32 v5, v9, v5
    dd 0xbe8000ff, 0x7fffffff    ; 00958: s_mov_b32 s0, 0x7fffffff
    dd 0xbf870481    ; 00960: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf112102, 0x00030000, 0x03400602    ; 00964: v_dual_add_f32 v2, v2, v3 :: v_dual_bitop2_b32 v3, s0, v6 bitop3:0x40
    dd 0xbf870111    ; 00970: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf555090, 0x00050090, 0x09000207    ; 00974: v_dual_lshrrev_b32 v7, 16, v5 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0x7e0602fa, 0xff016103    ; 00980: v_mov_b32_dpp v3, v3 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870192    ; 00988: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x360e0e81    ; 0098c: v_and_b32_e32 v7, 1, v7
    dd 0x36121281    ; 00990: v_and_b32_e32 v9, 1, v9
    dd 0xbf870193    ; 00994: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4140100, 0x02020706    ; 00998: v_cmp_gt_f32_e64 s0, |v6|, v3
    dd 0xd6550005, 0x03fe0f05, 0x00007fff    ; 009a0: v_add3_u32 v5, v5, v7, 0x7fff
    dd 0xbf870193    ; 009ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6550002, 0x03fe1302, 0x00007fff    ; 009b0: v_add3_u32 v2, v2, v9, 0x7fff
    dd 0xd5010203, 0x00020d03    ; 009bc: v_cndmask_b32_e64 v3, v3, |v6|, s0
    dd 0xbf870193    ; 009c4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36120aff, 0xffff0000    ; 009c8: v_and_b32_e32 v9, 0xffff0000, v5
    dd 0x360a04ff, 0xffff0000    ; 009d0: v_and_b32_e32 v5, 0xffff0000, v2
    dd 0xbf870113    ; 009d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e0402fa, 0xff016203    ; 009dc: v_mov_b32_dpp v2, v3 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xd4140300, 0x02020b09    ; 009e4: v_cmp_gt_f32_e64 s0, |v9|, |v5|
    dd 0xbf870092    ; 009ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4140001, 0x02020503    ; 009f0: v_cmp_gt_f32_e64 s1, v3, v2
    dd 0xcf249105, 0x00090102, 0x02010306    ; 009f8: v_dual_cndmask_b32 v6, v5, v9, s0 :: v_dual_cndmask_b32 v2, v2, v3, s1
    dd 0xbf870111    ; 00a04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36060cff, 0x7fffffff    ; 00a08: v_and_b32_e32 v3, 0x7fffffff, v6
    dd 0x7e0e02fa, 0xff016402    ; 00a10: v_mov_b32_dpp v7, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 00a18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e0602fa, 0xff016103    ; 00a1c: v_mov_b32_dpp v3, v3 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd4140000, 0x02020f02    ; 00a24: v_cmp_gt_f32_e64 s0, v2, v7
    dd 0xbf870112    ; 00a2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4140101, 0x02020706    ; 00a30: v_cmp_gt_f32_e64 s1, |v6|, v3
    dd 0xd5010002, 0x00020507    ; 00a38: v_cndmask_b32_e64 v2, v7, v2, s0
    dd 0xbf870112    ; 00a40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010203, 0x00060d03    ; 00a44: v_cndmask_b32_e64 v3, v3, |v6|, s1
    dd 0x7e0c02fa, 0xff016802    ; 00a4c: v_mov_b32_dpp v6, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 00a54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e0e02fa, 0xff016203    ; 00a58: v_mov_b32_dpp v7, v3 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xd4140000, 0x02020d02    ; 00a60: v_cmp_gt_f32_e64 s0, v2, v6
    dd 0xbf870092    ; 00a68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4140001, 0x02020f03    ; 00a6c: v_cmp_gt_f32_e64 s1, v3, v7
    dd 0xcf249106, 0x00020107, 0x03010302    ; 00a74: v_dual_cndmask_b32 v2, v6, v2, s0 :: v_dual_cndmask_b32 v3, v7, v3, s1
    dd 0xbf870111    ; 00a80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c0404ff, 0x01c00000    ; 00a84: v_max_num_f32_e32 v2, 0x1c00000, v2
    dd 0x7e0c02fa, 0xff016403    ; 00a8c: v_mov_b32_dpp v6, v3 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 00a94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4140000, 0x02020d03    ; 00a98: v_cmp_gt_f32_e64 s0, v3, v6
    dd 0xd5010003, 0x00020706    ; 00aa0: v_cndmask_b32_e64 v3, v6, v3, s0
    dd 0xbf870091    ; 00aa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e0c02fa, 0xff016803    ; 00aac: v_mov_b32_dpp v6, v3 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xd4140000, 0x02020d03    ; 00ab4: v_cmp_gt_f32_e64 s0, v3, v6
    dd 0xbf870091    ; 00abc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x00020706    ; 00ac0: v_cndmask_b32_e64 v3, v6, v3, s0
    dd 0x2c0606ff, 0x01c00000    ; 00ac8: v_max_num_f32_e32 v3, 0x1c00000, v3
    dd 0xbf870091    ; 00ad0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc284002, 0x0a01ff02, 0x3e2aaaab    ; 00ad4: v_pk_mul_f32 v[2:3], v[2:3], 0x3e2aaaab op_sel_hi:[1,0]
    dd 0xcf555097, 0x00020097, 0x07000306    ; 00ae0: v_dual_lshrrev_b32 v6, 23, v2 :: v_dual_lshrrev_b32 v7, 23, v3
    dd 0x360606ff, 0x007fffff    ; 00aec: v_and_b32_e32 v3, 0x7fffff, v3
    dd 0x360404ff, 0x007fffff    ; 00af4: v_and_b32_e32 v2, 0x7fffff, v2
    dd 0xbf870112    ; 00afc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44d0000, 0x02020680    ; 00b00: v_cmp_ne_u32_e64 s0, 0, v3
    dd 0xd44d0001, 0x02020480    ; 00b08: v_cmp_ne_u32_e64 s1, 0, v2
    dd 0xbf870112    ; 00b10: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c02, 0x00020e80    ; 00b14: v_add_co_ci_u32_e64 v2, null, 0, v7, s0
    dd 0xd5207c03, 0x00060c80    ; 00b1c: v_add_co_ci_u32_e64 v3, null, 0, v6, s1
    dd 0xbf870112    ; 00b24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf451097, 0x00020090, 0x02000207    ; 00b28: v_dual_lshlrev_b32 v7, 23, v2 :: v_dual_lshlrev_b32 v2, 16, v2
    dd 0x30160697    ; 00b34: v_lshlrev_b32_e32 v11, 23, v3
    dd 0xbf870192    ; 00b38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x4c060eff, 0x7f000000    ; 00b3c: v_sub_nc_u32_e32 v3, 0x7f000000, v7
    dd 0xd5207c06, 0x00060d02    ; 00b44: v_add_co_ci_u32_e64 v6, null, v2, v6, s1
    dd 0xbf870113    ; 00b4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4c0416ff, 0x7f000000    ; 00b50: v_sub_nc_u32_e32 v2, 0x7f000000, v11
    dd 0x360c0cff, 0x00ff00ff    ; 00b58: v_and_b32_e32 v6, 0xff00ff, v6
    dd 0xbf870002    ; 00b60: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc284008, 0x1a020508    ; 00b64: v_pk_mul_f32 v[8:9], v[8:9], v[2:3]
    dd 0xcc284002, 0x1a020504    ; 00b6c: v_pk_mul_f32 v[2:3], v[4:5], v[2:3]
    dd 0xbe8000ff, 0x7fffffff    ; 00b74: s_mov_b32 s0, 0x7fffffff
    dd 0xbf870482    ; 00b7c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212106, 0x00000000, 0x05400907    ; 00b80: v_dual_mov_b32 v7, v6 :: v_dual_bitop2_b32 v5, s0, v9 bitop3:0x40
    dd 0xbe8000ff, 0x7fffffff    ; 00b8c: s_mov_b32 s0, 0x7fffffff
    dd 0xbf8704a9    ; 00b94: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf55209c, 0x00090000, 0x0440080b    ; 00b98: v_dual_lshrrev_b32 v11, 28, v9 :: v_dual_bitop2_b32 v4, s0, v8 bitop3:0x40
    dd 0xbe8000ff, 0x7fffffff    ; 00ba4: s_mov_b32 s0, 0x7fffffff
    dd 0xcf55209c, 0x00080000, 0x0940030c    ; 00bac: v_dual_lshrrev_b32 v12, 28, v8 :: v_dual_bitop2_b32 v9, s0, v3 bitop3:0x40
    dd 0x361004ff, 0x7fffffff    ; 00bb8: v_and_b32_e32 v8, 0x7fffffff, v2
    dd 0xcf55509c, 0x0003009c, 0x11000210    ; 00bc0: v_dual_lshrrev_b32 v16, 28, v3 :: v_dual_lshrrev_b32 v17, 28, v2
    dd 0xcf555096, 0x00050096, 0x13000412    ; 00bcc: v_dual_lshrrev_b32 v18, 22, v5 :: v_dual_lshrrev_b32 v19, 22, v4
    dd 0xcc294002, 0x0a01ff04, 0x4a800000    ; 00bd8: v_pk_add_f32 v[2:3], v[4:5], 0x4a800000 op_sel_hi:[1,0]
    dd 0xd44c0000, 0x02020af2    ; 00be4: v_cmp_gt_u32_e64 s0, 1.0, v5
    dd 0xd44c0001, 0x020208f2    ; 00bec: v_cmp_gt_u32_e64 s1, 1.0, v4
    dd 0x36161688    ; 00bf4: v_and_b32_e32 v11, 8, v11
    dd 0xcf552096, 0x00090088, 0x0c400c14    ; 00bf8: v_dual_lshrrev_b32 v20, 22, v9 :: v_dual_bitop2_b32 v12, 8, v12 bitop3:0x40
    dd 0x322a1096    ; 00c04: v_lshrrev_b32_e32 v21, 22, v8
    dd 0xcc29400e, 0x0a01ff08, 0x4a800000    ; 00c08: v_pk_add_f32 v[14:15], v[8:9], 0x4a800000 op_sel_hi:[1,0]
    dd 0xd44c0002, 0x020212f2    ; 00c14: v_cmp_gt_u32_e64 s2, 1.0, v9
    dd 0xd44c0003, 0x020210f2    ; 00c1c: v_cmp_gt_u32_e64 s3, 1.0, v8
    dd 0xd65c0007, 0x03fc0d07, 0xfedcba98    ; 00c24: v_permlanex16_b32 v7, v7, s6, 0xfedcba98
    dd 0x36242481    ; 00c30: v_and_b32_e32 v18, 1, v18
    dd 0x36262681    ; 00c34: v_and_b32_e32 v19, 1, v19
    dd 0xbe8600ff, 0xb5800000    ; 00c38: s_mov_b32 s6, 0xb5800000
    dd 0xbf8704b9    ; 00c40: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf410006, 0x00030006, 0x02000203    ; 00c44: v_dual_add_nc_u32 v3, s6, v3 :: v_dual_add_nc_u32 v2, s6, v2
    dd 0x36282881    ; 00c50: v_and_b32_e32 v20, 1, v20
    dd 0xbe8600ff, 0xb5800000    ; 00c54: s_mov_b32 s6, 0xb5800000
    dd 0xcf412006, 0x000f0081, 0x1540150f    ; 00c5c: v_dual_add_nc_u32 v15, s6, v15 :: v_dual_bitop2_b32 v21, 1, v21 bitop3:0x40
    dd 0x4a1c1cff, 0xb5800000    ; 00c68: v_add_nc_u32_e32 v14, 0xb5800000, v14
    dd 0xd6550005, 0x03fe2505, 0x001fffff    ; 00c70: v_add3_u32 v5, v5, v18, 0x1fffff
    dd 0xd6550004, 0x03fe2704, 0x001fffff    ; 00c7c: v_add3_u32 v4, v4, v19, 0x1fffff
    dd 0xd6550009, 0x03fe2909, 0x001fffff    ; 00c88: v_add3_u32 v9, v9, v20, 0x1fffff
    dd 0xd6550008, 0x03fe2b08, 0x001fffff    ; 00c94: v_add3_u32 v8, v8, v21, 0x1fffff
    dd 0xbf870113    ; 00ca0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf555096, 0x00050096, 0x04000405    ; 00ca4: v_dual_lshrrev_b32 v5, 22, v5 :: v_dual_lshrrev_b32 v4, 22, v4
    dd 0xcf555096, 0x00090096, 0x08000809    ; 00cb0: v_dual_lshrrev_b32 v9, 22, v9 :: v_dual_lshrrev_b32 v8, 22, v8
    dd 0xbe8600ff, 0xffffff04    ; 00cbc: s_mov_b32 s6, 0xffffff04
    dd 0xbf870482    ; 00cc4: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf410006, 0x00050006, 0x04000405    ; 00cc8: v_dual_add_nc_u32 v5, s6, v5 :: v_dual_add_nc_u32 v4, s6, v4
    dd 0xbe8600ff, 0xffffff04    ; 00cd4: s_mov_b32 s6, 0xffffff04
    dd 0xbf870482    ; 00cdc: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf410006, 0x00090006, 0x08000809    ; 00ce0: v_dual_add_nc_u32 v9, s6, v9 :: v_dual_add_nc_u32 v8, s6, v8
    dd 0xbf870112    ; 00cec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249105, 0x00030104, 0x02010203    ; 00cf0: v_dual_cndmask_b32 v3, v5, v3, s0 :: v_dual_cndmask_b32 v2, v4, v2, s1
    dd 0xcf249109, 0x020f0108, 0x05030e04    ; 00cfc: v_dual_cndmask_b32 v4, v9, v15, s2 :: v_dual_cndmask_b32 v5, v8, v14, s3
    dd 0xbf870192    ; 00d08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26060687    ; 00d0c: v_min_u32_e32 v3, 7, v3
    dd 0x26040487    ; 00d10: v_min_u32_e32 v2, 7, v2
    dd 0xbf870213    ; 00d14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x26080887    ; 00d18: v_min_u32_e32 v4, 7, v4
    dd 0x260a0a87    ; 00d1c: v_min_u32_e32 v5, 7, v5
    dd 0xbf870112    ; 00d20: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570004, 0x04111110    ; 00d24: v_and_or_b32 v4, v16, 8, v4
    dd 0xd6570005, 0x04151111    ; 00d2c: v_and_or_b32 v5, v17, 8, v5
    dd 0xbf870091    ; 00d34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf451084, 0x00040084, 0x05000504    ; 00d38: v_dual_lshlrev_b32 v4, 4, v4 :: v_dual_lshlrev_b32 v5, 4, v5
    dd 0xd6580003, 0x0412070b    ; 00d44: v_or3_b32 v3, v11, v3, v4
    dd 0xbf870112    ; 00d4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580002, 0x0416050c    ; 00d50: v_or3_b32 v2, v12, v2, v5
    dd 0xd6560003, 0x040d10fa, 0xff096103    ; 00d58: v_lshl_or_b32_e64_dpp v3, v3, 8, v3 row_xmask:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870112    ; 00d64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x040910fa, 0xff096102    ; 00d68: v_lshl_or_b32_e64_dpp v4, v2, 8, v2 row_xmask:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xd6560002, 0x040d20fa, 0xff096203    ; 00d74: v_lshl_or_b32_e64_dpp v2, v3, 16, v3 row_xmask:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870112    ; 00d80: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x041120fa, 0xff096204    ; 00d84: v_lshl_or_b32_e64_dpp v4, v4, 16, v4 row_xmask:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e0602fa, 0xff096402    ; 00d90: v_mov_b32_dpp v3, v2 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870002    ; 00d98: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e0a02fa, 0xff096404    ; 00d9c: v_mov_b32_dpp v5, v4 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe80206a    ; 00da4: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa50010    ; 00da8: s_cbranch_execz 16
    dd 0x36100088    ; 00dac: v_and_b32_e32 v8, 8, v0
    dd 0x84828604    ; 00db0: s_lshl_b64 s[2:3], s[4:5], 6
    dd 0x7e120280    ; 00db4: v_mov_b32_e32 v9, 0
    dd 0xa982020a    ; 00db8: s_add_nc_u64 s[2:3], s[10:11], s[2:3]
    dd 0x7e16030d    ; 00dbc: v_mov_b32_e32 v11, v13
    dd 0xbf870091    ; 00dc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x50141402    ; 00dc4: v_add_nc_u64_e32 v[10:11], s[2:3], v[10:11]
    dd 0x5010110a    ; 00dc8: v_add_nc_u64_e32 v[8:9], v[10:11], v[8:9]
    dd 0xbf880f9f    ; 00dcc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00dd0: s_clause 0x1
    dd 0xee06c07c, 0x02000000, 0x00000008    ; 00dd4: global_store_b64 v[8:9], v[4:5], off
    dd 0xee06c07c, 0x01000000, 0x00002008    ; 00de0: global_store_b64 v[8:9], v[2:3], off offset:32
    dd 0xbfc50000    ; 00dec: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 00df0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 00df4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 00df8: s_mov_b32 s0, exec_lo
    dd 0x7d940280    ; 00dfc: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50009    ; 00e00: s_cbranch_execz 9
    dd 0x7e000280    ; 00e04: v_mov_b32_e32 v0, 0
    dd 0x84808204    ; 00e08: s_lshl_b64 s[0:1], s[4:5], 2
    dd 0xd6560001, 0x04191107    ; 00e0c: v_lshl_or_b32 v1, v7, 8, v6
    dd 0xa980000c    ; 00e14: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0xbf880f9f    ; 00e18: s_wait_alu depctr_va_vdst(0)
    dd 0xee068000, 0x00800000, 0x00000000    ; 00e1c: global_store_b32 v0, v1, s[0:1]
    dd 0xbfb60003    ; 00e28: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 00e2c: s_endpgm
