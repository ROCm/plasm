; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; k_dsv41_csa2_compress_kv4: the CSA2 compressor of k_dsv41_csa2_compress (dsv41_e24a.cu) with packed FP4 output rows
; (256 B E2M1 + 32 B E4M3 scales) for DSV41_KV4. This file is the source of the blob.
; LDS 16 B, kernarg 128 B, code 11612 B.
bits 64

; ---- kernel descriptor ----
    db 0x10, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x80, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xb0, 0x05, 0x00, 0x00
    db 0x01, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xf4104700, 0xf8000068    ; 0001c: s_load_b128 s[28:31], s[0:1], 0x68 nv
    dd 0x9302ff72, 0x0004000c    ; 00024: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0x8b038f72    ; 0002c: s_and_b32 s3, ttmp6, 15
    dd 0x81028102    ; 00030: s_add_co_i32 s2, s2, 1
    dd 0xb884199c    ; 00034: s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x96020275    ; 00038: s_mul_i32 s2, ttmp9, s2
    dd 0xbf8704d9    ; 0003c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x81030203    ; 00040: s_add_co_i32 s3, s3, s2
    dd 0xbf068004    ; 00044: s_cmp_eq_u32 s4, 0
    dd 0x98260375    ; 00048: s_cselect_b32 s38, ttmp9, s3
    dd 0xbfc70000    ; 0004c: s_wait_kmcnt 0x0
    dd 0x81021c1d    ; 00050: s_add_co_i32 s2, s29, s28
    dd 0xbf090226    ; 00054: s_cmp_ge_u32 s38, s2
    dd 0xbfa20acf    ; 00058: s_cbranch_scc1 2767
    dd 0xbf850003    ; 0005c: s_clause 0x3
    dd 0xf4108100, 0xf8000000    ; 00060: s_load_b512 s[4:19], s[0:1], 0x0 nv
    dd 0xf4102900, 0xf8000078    ; 00068: s_load_b64 s[36:37], s[0:1], 0x78 nv
    dd 0xf4102880, 0xf8000060    ; 00070: s_load_b64 s[34:35], s[0:1], 0x60 nv
    dd 0xf4106500, 0xf8000040    ; 00078: s_load_b256 s[20:27], s[0:1], 0x40 nv
    dd 0x360c009f    ; 00080: v_and_b32_e32 v6, 31, v0
    dd 0x7e3a0500    ; 00084: v_readfirstlane_b32 s29, v0
    dd 0xbf0a1c26    ; 00088: s_cmp_lt_u32 s38, s28
    dd 0xbfc50000    ; 0008c: s_wait_xcnt 0x0
    dd 0xbe8000c1    ; 00090: s_mov_b32 s0, -1
    dd 0xd6570008, 0x0419fe1d, 0xffffffe0    ; 00094: v_and_or_b32 v8, s29, 0xffffffe0, v6
    dd 0xbfa2010d    ; 000a0: s_cbranch_scc1 269
    dd 0x81801c26    ; 000a4: s_sub_co_i32 s0, s38, s28
    dd 0x7e120280    ; 000a8: v_mov_b32_e32 v9, 0
    dd 0xbfc70000    ; 000ac: s_wait_kmcnt 0x0
    dd 0xf400208b, 0x01000000    ; 000b0: s_load_b64 s[2:3], s[22:23], s0 offset:0x0 scale_offset
    dd 0xbfc50000    ; 000b8: s_wait_xcnt 0x0
    dd 0xbe970080    ; 000bc: s_mov_b32 s23, 0
    dd 0xbfc70000    ; 000c0: s_wait_kmcnt 0x0
    dd 0xbe960002    ; 000c4: s_mov_b32 s22, s2
    dd 0xbf870009    ; 000c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84808916    ; 000cc: s_lshl_b64 s[0:1], s[22:23], 9
    dd 0xbf07801f    ; 000d0: s_cmp_lg_u32 s31, 0
    dd 0x50041000    ; 000d4: v_add_nc_u64_e32 v[2:3], s[0:1], v[8:9]
    dd 0x981c80c1    ; 000d8: s_cselect_b32 s28, -1, 0
    dd 0xbf06801f    ; 000dc: s_cmp_eq_u32 s31, 0
    dd 0xbfa20127    ; 000e0: s_cbranch_scc1 295
    dd 0xbf870001    ; 000e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520004, 0x00110302    ; 000e8: v_lshl_add_u64 v[4:5], v[2:3], 1, s[4:5]
    dd 0xee04807c, 0x00000001, 0x00000004    ; 000f0: global_load_u16 v1, v[4:5], off
    dd 0xbfc00000    ; 000fc: s_wait_loadcnt 0x0
    dd 0x30020290    ; 00100: v_lshlrev_b32_e32 v1, 16, v1
    dd 0x8b027e17    ; 00104: s_and_b32 s2, s23, exec_lo
    dd 0x98028081    ; 00108: s_cselect_b32 s2, 1, 0
    dd 0xbf870009    ; 0010c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078102    ; 00110: s_cmp_lg_u32 s2, 1
    dd 0xbfa20005    ; 00114: s_cbranch_scc1 5
    dd 0xd6520004, 0x00110502    ; 00118: v_lshl_add_u64 v[4:5], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x00000001, 0x00000004    ; 00120: global_load_b32 v1, v[4:5], off
    dd 0xbe970080    ; 0012c: s_mov_b32 s23, 0
    dd 0xbe960003    ; 00130: s_mov_b32 s22, s3
    dd 0xbf870009    ; 00134: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84828916    ; 00138: s_lshl_b64 s[2:3], s[22:23], 9
    dd 0xbf078024    ; 0013c: s_cmp_lg_u32 s36, 0
    dd 0xbfc50000    ; 00140: s_wait_xcnt 0x0
    dd 0x50081002    ; 00144: v_add_nc_u64_e32 v[4:5], s[2:3], v[8:9]
    dd 0x981680c1    ; 00148: s_cselect_b32 s22, -1, 0
    dd 0xbf068024    ; 0014c: s_cmp_eq_u32 s36, 0
    dd 0xbf870001    ; 00150: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x00310504    ; 00154: v_lshl_add_u64 v[10:11], v[4:5], 2, s[12:13]
    dd 0xbfc00000    ; 0015c: s_wait_loadcnt 0x0
    dd 0xee06807c, 0x00800000, 0x0000000a    ; 00160: global_store_b32 v[10:11], v1, off
    dd 0xbfa2010b    ; 0016c: s_cbranch_scc1 267
    dd 0xd652000a, 0x00190302    ; 00170: v_lshl_add_u64 v[10:11], v[2:3], 1, s[6:7]
    dd 0xee04807c, 0x00000001, 0x0000000a    ; 00178: global_load_u16 v1, v[10:11], off
    dd 0xbfc00000    ; 00184: s_wait_loadcnt 0x0
    dd 0x30020290    ; 00188: v_lshlrev_b32_e32 v1, 16, v1
    dd 0x8b177e17    ; 0018c: s_and_b32 s23, s23, exec_lo
    dd 0x98178081    ; 00190: s_cselect_b32 s23, 1, 0
    dd 0xbf870009    ; 00194: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078117    ; 00198: s_cmp_lg_u32 s23, 1
    dd 0xbfa20005    ; 0019c: s_cbranch_scc1 5
    dd 0xd6520002, 0x00190502    ; 001a0: v_lshl_add_u64 v[2:3], v[2:3], 2, s[6:7]
    dd 0xee05007c, 0x00000001, 0x00000002    ; 001a8: global_load_b32 v1, v[2:3], off
    dd 0xca200080, 0x0b0a10ff, 0x00000080    ; 001b4: v_dual_mov_b32 v11, 0 :: v_dual_add_nc_u32 v10, 0x80, v8
    dd 0xd6520004, 0x00390504    ; 001c0: v_lshl_add_u64 v[4:5], v[4:5], 2, s[14:15]
    dd 0x8b177e1c    ; 001c8: s_and_b32 s23, s28, exec_lo
    dd 0x98178081    ; 001cc: s_cselect_b32 s23, 1, 0
    dd 0xbfc50000    ; 001d0: s_wait_xcnt 0x0
    dd 0x50041400    ; 001d4: v_add_nc_u64_e32 v[2:3], s[0:1], v[10:11]
    dd 0xbf078117    ; 001d8: s_cmp_lg_u32 s23, 1
    dd 0xbfc00000    ; 001dc: s_wait_loadcnt 0x0
    dd 0xee06807c, 0x00800000, 0x00000004    ; 001e0: global_store_b32 v[4:5], v1, off
    dd 0xbfa200f2    ; 001ec: s_cbranch_scc1 242
    dd 0xd6520004, 0x00110302    ; 001f0: v_lshl_add_u64 v[4:5], v[2:3], 1, s[4:5]
    dd 0xbe970080    ; 001f8: s_mov_b32 s23, 0
    dd 0xee04807c, 0x00000001, 0x00000004    ; 001fc: global_load_u16 v1, v[4:5], off
    dd 0xbfc00000    ; 00208: s_wait_loadcnt 0x0
    dd 0x30020290    ; 0020c: v_lshlrev_b32_e32 v1, 16, v1
    dd 0x8b177e17    ; 00210: s_and_b32 s23, s23, exec_lo
    dd 0x98178081    ; 00214: s_cselect_b32 s23, 1, 0
    dd 0xbf870009    ; 00218: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078117    ; 0021c: s_cmp_lg_u32 s23, 1
    dd 0xbfa20005    ; 00220: s_cbranch_scc1 5
    dd 0xd6520004, 0x00110502    ; 00224: v_lshl_add_u64 v[4:5], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x00000001, 0x00000004    ; 0022c: global_load_b32 v1, v[4:5], off
    dd 0xbfc50000    ; 00238: s_wait_xcnt 0x0
    dd 0x50081402    ; 0023c: v_add_nc_u64_e32 v[4:5], s[2:3], v[10:11]
    dd 0x8b177e16    ; 00240: s_and_b32 s23, s22, exec_lo
    dd 0x98178081    ; 00244: s_cselect_b32 s23, 1, 0
    dd 0xbf870099    ; 00248: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf078117    ; 0024c: s_cmp_lg_u32 s23, 1
    dd 0xd652000a, 0x00310504    ; 00250: v_lshl_add_u64 v[10:11], v[4:5], 2, s[12:13]
    dd 0xbfc00000    ; 00258: s_wait_loadcnt 0x0
    dd 0xee06807c, 0x00800000, 0x0000000a    ; 0025c: global_store_b32 v[10:11], v1, off
    dd 0xbfa200da    ; 00268: s_cbranch_scc1 218
    dd 0xd652000a, 0x00190302    ; 0026c: v_lshl_add_u64 v[10:11], v[2:3], 1, s[6:7]
    dd 0xbe970080    ; 00274: s_mov_b32 s23, 0
    dd 0xee04807c, 0x00000001, 0x0000000a    ; 00278: global_load_u16 v1, v[10:11], off
    dd 0xbfc00000    ; 00284: s_wait_loadcnt 0x0
    dd 0x30020290    ; 00288: v_lshlrev_b32_e32 v1, 16, v1
    dd 0x8b177e17    ; 0028c: s_and_b32 s23, s23, exec_lo
    dd 0x98178081    ; 00290: s_cselect_b32 s23, 1, 0
    dd 0xbf870009    ; 00294: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078117    ; 00298: s_cmp_lg_u32 s23, 1
    dd 0xbfa20005    ; 0029c: s_cbranch_scc1 5
    dd 0xd6520002, 0x00190502    ; 002a0: v_lshl_add_u64 v[2:3], v[2:3], 2, s[6:7]
    dd 0xee05007c, 0x00000001, 0x00000002    ; 002a8: global_load_b32 v1, v[2:3], off
    dd 0xca200080, 0x0b0a10ff, 0x00000100    ; 002b4: v_dual_mov_b32 v11, 0 :: v_dual_add_nc_u32 v10, 0x100, v8
    dd 0xd6520004, 0x00390504    ; 002c0: v_lshl_add_u64 v[4:5], v[4:5], 2, s[14:15]
    dd 0x8b177e1c    ; 002c8: s_and_b32 s23, s28, exec_lo
    dd 0x98178081    ; 002cc: s_cselect_b32 s23, 1, 0
    dd 0xbfc50000    ; 002d0: s_wait_xcnt 0x0
    dd 0x50041400    ; 002d4: v_add_nc_u64_e32 v[2:3], s[0:1], v[10:11]
    dd 0xbf078117    ; 002d8: s_cmp_lg_u32 s23, 1
    dd 0xbfc00000    ; 002dc: s_wait_loadcnt 0x0
    dd 0xee06807c, 0x00800000, 0x00000004    ; 002e0: global_store_b32 v[4:5], v1, off
    dd 0xbfa200c0    ; 002ec: s_cbranch_scc1 192
    dd 0xd6520004, 0x00110302    ; 002f0: v_lshl_add_u64 v[4:5], v[2:3], 1, s[4:5]
    dd 0xbe970080    ; 002f8: s_mov_b32 s23, 0
    dd 0xee04807c, 0x00000001, 0x00000004    ; 002fc: global_load_u16 v1, v[4:5], off
    dd 0xbfc00000    ; 00308: s_wait_loadcnt 0x0
    dd 0x30020290    ; 0030c: v_lshlrev_b32_e32 v1, 16, v1
    dd 0x8b177e17    ; 00310: s_and_b32 s23, s23, exec_lo
    dd 0x98178081    ; 00314: s_cselect_b32 s23, 1, 0
    dd 0xbf870009    ; 00318: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078117    ; 0031c: s_cmp_lg_u32 s23, 1
    dd 0xbfa20005    ; 00320: s_cbranch_scc1 5
    dd 0xd6520004, 0x00110502    ; 00324: v_lshl_add_u64 v[4:5], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x00000001, 0x00000004    ; 0032c: global_load_b32 v1, v[4:5], off
    dd 0xbfc50000    ; 00338: s_wait_xcnt 0x0
    dd 0x50081402    ; 0033c: v_add_nc_u64_e32 v[4:5], s[2:3], v[10:11]
    dd 0x8b177e16    ; 00340: s_and_b32 s23, s22, exec_lo
    dd 0x98178081    ; 00344: s_cselect_b32 s23, 1, 0
    dd 0xbf870099    ; 00348: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf078117    ; 0034c: s_cmp_lg_u32 s23, 1
    dd 0xd652000a, 0x00310504    ; 00350: v_lshl_add_u64 v[10:11], v[4:5], 2, s[12:13]
    dd 0xbfc00000    ; 00358: s_wait_loadcnt 0x0
    dd 0xee06807c, 0x00800000, 0x0000000a    ; 0035c: global_store_b32 v[10:11], v1, off
    dd 0xbfa200a8    ; 00368: s_cbranch_scc1 168
    dd 0xd652000a, 0x00190302    ; 0036c: v_lshl_add_u64 v[10:11], v[2:3], 1, s[6:7]
    dd 0xbe970080    ; 00374: s_mov_b32 s23, 0
    dd 0xee04807c, 0x00000001, 0x0000000a    ; 00378: global_load_u16 v1, v[10:11], off
    dd 0xbfc00000    ; 00384: s_wait_loadcnt 0x0
    dd 0x30020290    ; 00388: v_lshlrev_b32_e32 v1, 16, v1
    dd 0x8b177e17    ; 0038c: s_and_b32 s23, s23, exec_lo
    dd 0x98178081    ; 00390: s_cselect_b32 s23, 1, 0
    dd 0xbf870009    ; 00394: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078117    ; 00398: s_cmp_lg_u32 s23, 1
    dd 0xbfa20005    ; 0039c: s_cbranch_scc1 5
    dd 0xd6520002, 0x00190502    ; 003a0: v_lshl_add_u64 v[2:3], v[2:3], 2, s[6:7]
    dd 0xee05007c, 0x00000001, 0x00000002    ; 003a8: global_load_b32 v1, v[2:3], off
    dd 0xca200080, 0x0b0a10ff, 0x00000180    ; 003b4: v_dual_mov_b32 v11, 0 :: v_dual_add_nc_u32 v10, 0x180, v8
    dd 0xd6520004, 0x00390504    ; 003c0: v_lshl_add_u64 v[4:5], v[4:5], 2, s[14:15]
    dd 0xbfc50000    ; 003c8: s_wait_xcnt 0x0
    dd 0xbf870002    ; 003cc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50041400    ; 003d0: v_add_nc_u64_e32 v[2:3], s[0:1], v[10:11]
    dd 0x8b007e1c    ; 003d4: s_and_b32 s0, s28, exec_lo
    dd 0x98008081    ; 003d8: s_cselect_b32 s0, 1, 0
    dd 0xbfc00000    ; 003dc: s_wait_loadcnt 0x0
    dd 0xee06807c, 0x00800000, 0x00000004    ; 003e0: global_store_b32 v[4:5], v1, off
    dd 0xbf078100    ; 003ec: s_cmp_lg_u32 s0, 1
    dd 0xbfa2008d    ; 003f0: s_cbranch_scc1 141
    dd 0xd6520004, 0x00110302    ; 003f4: v_lshl_add_u64 v[4:5], v[2:3], 1, s[4:5]
    dd 0xbe800080    ; 003fc: s_mov_b32 s0, 0
    dd 0xee04807c, 0x00000001, 0x00000004    ; 00400: global_load_u16 v1, v[4:5], off
    dd 0xbfc00000    ; 0040c: s_wait_loadcnt 0x0
    dd 0x30020290    ; 00410: v_lshlrev_b32_e32 v1, 16, v1
    dd 0x8b007e00    ; 00414: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 00418: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 0041c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 00420: s_cmp_lg_u32 s0, 1
    dd 0xbfa20005    ; 00424: s_cbranch_scc1 5
    dd 0xd6520004, 0x00110502    ; 00428: v_lshl_add_u64 v[4:5], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x00000001, 0x00000004    ; 00430: global_load_b32 v1, v[4:5], off
    dd 0xbfc50000    ; 0043c: s_wait_xcnt 0x0
    dd 0x50081402    ; 00440: v_add_nc_u64_e32 v[4:5], s[2:3], v[10:11]
    dd 0x8b007e16    ; 00444: s_and_b32 s0, s22, exec_lo
    dd 0x98008081    ; 00448: s_cselect_b32 s0, 1, 0
    dd 0xbf870099    ; 0044c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf078100    ; 00450: s_cmp_lg_u32 s0, 1
    dd 0xd652000a, 0x00310504    ; 00454: v_lshl_add_u64 v[10:11], v[4:5], 2, s[12:13]
    dd 0xbfc00000    ; 0045c: s_wait_loadcnt 0x0
    dd 0xee06807c, 0x00800000, 0x0000000a    ; 00460: global_store_b32 v[10:11], v1, off
    dd 0xbfa20075    ; 0046c: s_cbranch_scc1 117
    dd 0xd652000a, 0x00190302    ; 00470: v_lshl_add_u64 v[10:11], v[2:3], 1, s[6:7]
    dd 0xbe800080    ; 00478: s_mov_b32 s0, 0
    dd 0xee04807c, 0x00000001, 0x0000000a    ; 0047c: global_load_u16 v1, v[10:11], off
    dd 0xbfc00000    ; 00488: s_wait_loadcnt 0x0
    dd 0x30020290    ; 0048c: v_lshlrev_b32_e32 v1, 16, v1
    dd 0x8b007e00    ; 00490: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 00494: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 00498: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 0049c: s_cmp_lg_u32 s0, 1
    dd 0xbfa20005    ; 004a0: s_cbranch_scc1 5
    dd 0xd6520002, 0x00190502    ; 004a4: v_lshl_add_u64 v[2:3], v[2:3], 2, s[6:7]
    dd 0xee05007c, 0x00000001, 0x00000002    ; 004ac: global_load_b32 v1, v[2:3], off
    dd 0xbfc50000    ; 004b8: s_wait_xcnt 0x0
    dd 0xd6520002, 0x00390504    ; 004bc: v_lshl_add_u64 v[2:3], v[4:5], 2, s[14:15]
    dd 0xbe800080    ; 004c4: s_mov_b32 s0, 0
    dd 0xbfc00000    ; 004c8: s_wait_loadcnt 0x0
    dd 0xee06807c, 0x00800000, 0x00000002    ; 004cc: global_store_b32 v[2:3], v1, off
    dd 0x8b6a007e    ; 004d8: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa309ae    ; 004dc: s_cbranch_vccz 2478
    dd 0xbea70080    ; 004e0: s_mov_b32 s39, 0
    dd 0xbf870009    ; 004e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84808426    ; 004e8: s_lshl_b64 s[0:1], s[38:39], 4
    dd 0xbf07821e    ; 004ec: s_cmp_lg_u32 s30, 2
    dd 0xbfc70000    ; 004f0: s_wait_kmcnt 0x0
    dd 0xa9820014    ; 004f4: s_add_nc_u64 s[2:3], s[20:21], s[0:1]
    dd 0xbf850001    ; 004f8: s_clause 0x1
    dd 0xf4000381, 0xf8000000    ; 004fc: s_load_b32 s14, s[2:3], 0x0
    dd 0xf4002301, 0xf8000008    ; 00504: s_load_b64 s[12:13], s[2:3], 0x8
    dd 0xbfa1001a    ; 0050c: s_cbranch_scc0 26
    dd 0x7e120280    ; 00510: v_mov_b32_e32 v9, 0
    dd 0xbfc70000    ; 00514: s_wait_kmcnt 0x0
    dd 0x860f9f0e    ; 00518: s_ashr_i32 s15, s14, 31
    dd 0xbf870009    ; 0051c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8494890e    ; 00520: s_lshl_b64 s[20:21], s[14:15], 9
    dd 0xbf06801f    ; 00524: s_cmp_eq_u32 s31, 0
    dd 0x50041014    ; 00528: v_add_nc_u64_e32 v[2:3], s[20:21], v[8:9]
    dd 0x980080c1    ; 0052c: s_cselect_b32 s0, -1, 0
    dd 0xbf07801f    ; 00530: s_cmp_lg_u32 s31, 0
    dd 0x980180c1    ; 00534: s_cselect_b32 s1, -1, 0
    dd 0x8b6a007e    ; 00538: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa40048    ; 0053c: s_cbranch_vccnz 72
    dd 0xd6520004, 0x00110302    ; 00540: v_lshl_add_u64 v[4:5], v[2:3], 1, s[4:5]
    dd 0xbe8f0080    ; 00548: s_mov_b32 s15, 0
    dd 0xee04807c, 0x00000001, 0x00000004    ; 0054c: global_load_u16 v1, v[4:5], off
    dd 0xbfc00000    ; 00558: s_wait_loadcnt 0x0
    dd 0x30020290    ; 0055c: v_lshlrev_b32_e32 v1, 16, v1
    dd 0x8b0f7e0f    ; 00560: s_and_b32 s15, s15, exec_lo
    dd 0x980f8081    ; 00564: s_cselect_b32 s15, 1, 0
    dd 0xbf870009    ; 00568: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf07810f    ; 0056c: s_cmp_lg_u32 s15, 1
    dd 0xbfa10041    ; 00570: s_cbranch_scc0 65
    dd 0xbfa00045    ; 00574: s_branch 69
    dd 0xbfa600ec    ; 00578: s_cbranch_execnz 236
    dd 0xbfa0043f    ; 0057c: s_branch 1087
    dd 0xbe9700c1    ; 00580: s_mov_b32 s23, -1
    dd 0xbf8704a9    ; 00584: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b027e17    ; 00588: s_and_b32 s2, s23, exec_lo
    dd 0x98028081    ; 0058c: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 00590: s_cmp_lg_u32 s2, 1
    dd 0xbfa1fee0    ; 00594: s_cbranch_scc0 65248
    dd 0xbfa0fee4    ; 00598: s_branch 65252
    dd 0xbe9700c1    ; 0059c: s_mov_b32 s23, -1
    dd 0xbf8704a9    ; 005a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b177e17    ; 005a4: s_and_b32 s23, s23, exec_lo
    dd 0x98178081    ; 005a8: s_cselect_b32 s23, 1, 0
    dd 0xbf078117    ; 005ac: s_cmp_lg_u32 s23, 1
    dd 0xbfa1fefb    ; 005b0: s_cbranch_scc0 65275
    dd 0xbfa0feff    ; 005b4: s_branch 65279
    dd 0xbe9700c1    ; 005b8: s_mov_b32 s23, -1
    dd 0xbf8704a9    ; 005bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b177e17    ; 005c0: s_and_b32 s23, s23, exec_lo
    dd 0x98178081    ; 005c4: s_cselect_b32 s23, 1, 0
    dd 0xbf078117    ; 005c8: s_cmp_lg_u32 s23, 1
    dd 0xbfa1ff15    ; 005cc: s_cbranch_scc0 65301
    dd 0xbfa0ff19    ; 005d0: s_branch 65305
    dd 0xbe9700c1    ; 005d4: s_mov_b32 s23, -1
    dd 0xbf8704a9    ; 005d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b177e17    ; 005dc: s_and_b32 s23, s23, exec_lo
    dd 0x98178081    ; 005e0: s_cselect_b32 s23, 1, 0
    dd 0xbf078117    ; 005e4: s_cmp_lg_u32 s23, 1
    dd 0xbfa1ff2d    ; 005e8: s_cbranch_scc0 65325
    dd 0xbfa0ff31    ; 005ec: s_branch 65329
    dd 0xbe9700c1    ; 005f0: s_mov_b32 s23, -1
    dd 0xbf8704a9    ; 005f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b177e17    ; 005f8: s_and_b32 s23, s23, exec_lo
    dd 0x98178081    ; 005fc: s_cselect_b32 s23, 1, 0
    dd 0xbf078117    ; 00600: s_cmp_lg_u32 s23, 1
    dd 0xbfa1ff47    ; 00604: s_cbranch_scc0 65351
    dd 0xbfa0ff4b    ; 00608: s_branch 65355
    dd 0xbe9700c1    ; 0060c: s_mov_b32 s23, -1
    dd 0xbf8704a9    ; 00610: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b177e17    ; 00614: s_and_b32 s23, s23, exec_lo
    dd 0x98178081    ; 00618: s_cselect_b32 s23, 1, 0
    dd 0xbf078117    ; 0061c: s_cmp_lg_u32 s23, 1
    dd 0xbfa1ff5f    ; 00620: s_cbranch_scc0 65375
    dd 0xbfa0ff63    ; 00624: s_branch 65379
    dd 0xbe8000c1    ; 00628: s_mov_b32 s0, -1
    dd 0xbf8704a9    ; 0062c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b007e00    ; 00630: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 00634: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00638: s_cmp_lg_u32 s0, 1
    dd 0xbfa1ff7a    ; 0063c: s_cbranch_scc0 65402
    dd 0xbfa0ff7e    ; 00640: s_branch 65406
    dd 0xbe8000c1    ; 00644: s_mov_b32 s0, -1
    dd 0xbf8704a9    ; 00648: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b007e00    ; 0064c: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 00650: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00654: s_cmp_lg_u32 s0, 1
    dd 0xbfa1ff92    ; 00658: s_cbranch_scc0 65426
    dd 0xbfa0ff96    ; 0065c: s_branch 65430
    dd 0xbe8f00c1    ; 00660: s_mov_b32 s15, -1
    dd 0xbf8704a9    ; 00664: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b0f7e0f    ; 00668: s_and_b32 s15, s15, exec_lo
    dd 0x980f8081    ; 0066c: s_cselect_b32 s15, 1, 0
    dd 0xbf07810f    ; 00670: s_cmp_lg_u32 s15, 1
    dd 0xbfa20005    ; 00674: s_cbranch_scc1 5
    dd 0xd6520002, 0x00110502    ; 00678: v_lshl_add_u64 v[2:3], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x00000001, 0x00000002    ; 00680: global_load_b32 v1, v[2:3], off
    dd 0xbfc50000    ; 0068c: s_wait_xcnt 0x0
    dd 0xca200080, 0x030210ff, 0x00000080    ; 00690: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, 0x80, v8
    dd 0x8b0f7e01    ; 0069c: s_and_b32 s15, s1, exec_lo
    dd 0x980f8081    ; 006a0: s_cselect_b32 s15, 1, 0
    dd 0xbf870099    ; 006a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf07810f    ; 006a8: s_cmp_lg_u32 s15, 1
    dd 0x50040414    ; 006ac: v_add_nc_u64_e32 v[2:3], s[20:21], v[2:3]
    dd 0xbfa20010    ; 006b0: s_cbranch_scc1 16
    dd 0xbf870001    ; 006b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520004, 0x00110302    ; 006b8: v_lshl_add_u64 v[4:5], v[2:3], 1, s[4:5]
    dd 0xbe8f0080    ; 006c0: s_mov_b32 s15, 0
    dd 0xee04807c, 0x00000004, 0x00000004    ; 006c4: global_load_u16 v4, v[4:5], off
    dd 0xbfc00000    ; 006d0: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 006d4: s_wait_xcnt 0x0
    dd 0x30080890    ; 006d8: v_lshlrev_b32_e32 v4, 16, v4
    dd 0x8b0f7e0f    ; 006dc: s_and_b32 s15, s15, exec_lo
    dd 0x980f8081    ; 006e0: s_cselect_b32 s15, 1, 0
    dd 0xbf870009    ; 006e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf07810f    ; 006e8: s_cmp_lg_u32 s15, 1
    dd 0xbfa10007    ; 006ec: s_cbranch_scc0 7
    dd 0xbfa0000b    ; 006f0: s_branch 11
    dd 0xbe8f00c1    ; 006f4: s_mov_b32 s15, -1
    dd 0xbf8704a9    ; 006f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b0f7e0f    ; 006fc: s_and_b32 s15, s15, exec_lo
    dd 0x980f8081    ; 00700: s_cselect_b32 s15, 1, 0
    dd 0xbf07810f    ; 00704: s_cmp_lg_u32 s15, 1
    dd 0xbfa20005    ; 00708: s_cbranch_scc1 5
    dd 0xd6520002, 0x00110502    ; 0070c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x00000004, 0x00000002    ; 00714: global_load_b32 v4, v[2:3], off
    dd 0xbfc50000    ; 00720: s_wait_xcnt 0x0
    dd 0xca200080, 0x030210ff, 0x00000100    ; 00724: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, 0x100, v8
    dd 0x8b0f7e01    ; 00730: s_and_b32 s15, s1, exec_lo
    dd 0x980f8081    ; 00734: s_cselect_b32 s15, 1, 0
    dd 0xbf870099    ; 00738: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf07810f    ; 0073c: s_cmp_lg_u32 s15, 1
    dd 0x50040414    ; 00740: v_add_nc_u64_e32 v[2:3], s[20:21], v[2:3]
    dd 0xbfa2000f    ; 00744: s_cbranch_scc1 15
    dd 0xbf870001    ; 00748: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x00110302    ; 0074c: v_lshl_add_u64 v[10:11], v[2:3], 1, s[4:5]
    dd 0xbe8f0080    ; 00754: s_mov_b32 s15, 0
    dd 0xee04807c, 0x00000005, 0x0000000a    ; 00758: global_load_u16 v5, v[10:11], off
    dd 0xbfc00000    ; 00764: s_wait_loadcnt 0x0
    dd 0x300a0a90    ; 00768: v_lshlrev_b32_e32 v5, 16, v5
    dd 0x8b0f7e0f    ; 0076c: s_and_b32 s15, s15, exec_lo
    dd 0x980f8081    ; 00770: s_cselect_b32 s15, 1, 0
    dd 0xbf870009    ; 00774: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf07810f    ; 00778: s_cmp_lg_u32 s15, 1
    dd 0xbfa10007    ; 0077c: s_cbranch_scc0 7
    dd 0xbfa0000b    ; 00780: s_branch 11
    dd 0xbe8f00c1    ; 00784: s_mov_b32 s15, -1
    dd 0xbf8704a9    ; 00788: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b0f7e0f    ; 0078c: s_and_b32 s15, s15, exec_lo
    dd 0x980f8081    ; 00790: s_cselect_b32 s15, 1, 0
    dd 0xbf07810f    ; 00794: s_cmp_lg_u32 s15, 1
    dd 0xbfa20005    ; 00798: s_cbranch_scc1 5
    dd 0xd6520002, 0x00110502    ; 0079c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x00000005, 0x00000002    ; 007a4: global_load_b32 v5, v[2:3], off
    dd 0xbfc50000    ; 007b0: s_wait_xcnt 0x0
    dd 0xca200080, 0x030210ff, 0x00000180    ; 007b4: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, 0x180, v8
    dd 0x8b017e01    ; 007c0: s_and_b32 s1, s1, exec_lo
    dd 0x98018081    ; 007c4: s_cselect_b32 s1, 1, 0
    dd 0xbf870099    ; 007c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf078101    ; 007cc: s_cmp_lg_u32 s1, 1
    dd 0x50040414    ; 007d0: v_add_nc_u64_e32 v[2:3], s[20:21], v[2:3]
    dd 0xbfa2000f    ; 007d4: s_cbranch_scc1 15
    dd 0xbf870001    ; 007d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x00110302    ; 007dc: v_lshl_add_u64 v[10:11], v[2:3], 1, s[4:5]
    dd 0xbe810080    ; 007e4: s_mov_b32 s1, 0
    dd 0xee04807c, 0x00000007, 0x0000000a    ; 007e8: global_load_u16 v7, v[10:11], off
    dd 0xbfc00000    ; 007f4: s_wait_loadcnt 0x0
    dd 0x300e0e90    ; 007f8: v_lshlrev_b32_e32 v7, 16, v7
    dd 0x8b017e01    ; 007fc: s_and_b32 s1, s1, exec_lo
    dd 0x98018081    ; 00800: s_cselect_b32 s1, 1, 0
    dd 0xbf870009    ; 00804: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078101    ; 00808: s_cmp_lg_u32 s1, 1
    dd 0xbfa10007    ; 0080c: s_cbranch_scc0 7
    dd 0xbfa0000b    ; 00810: s_branch 11
    dd 0xbe8100c1    ; 00814: s_mov_b32 s1, -1
    dd 0xbf8704a9    ; 00818: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b017e01    ; 0081c: s_and_b32 s1, s1, exec_lo
    dd 0x98018081    ; 00820: s_cselect_b32 s1, 1, 0
    dd 0xbf078101    ; 00824: s_cmp_lg_u32 s1, 1
    dd 0xbfa20005    ; 00828: s_cbranch_scc1 5
    dd 0xd6520002, 0x00110502    ; 0082c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x00000007, 0x00000002    ; 00834: global_load_b32 v7, v[2:3], off
    dd 0xbfc00000    ; 00840: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 00844: s_wait_xcnt 0x0
    dd 0xd6100002, 0x02052101    ; 00848: v_bfe_u32 v2, v1, 16, 1
    dd 0xd6100003, 0x02052104    ; 00850: v_bfe_u32 v3, v4, 16, 1
    dd 0xd6100009, 0x02052105    ; 00858: v_bfe_u32 v9, v5, 16, 1
    dd 0xd610000a, 0x02052107    ; 00860: v_bfe_u32 v10, v7, 16, 1
    dd 0xbf870214    ; 00868: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550002, 0x03fe0501, 0x00007fff    ; 0086c: v_add3_u32 v2, v1, v2, 0x7fff
    dd 0xd6550003, 0x03fe0704, 0x00007fff    ; 00878: v_add3_u32 v3, v4, v3, 0x7fff
    dd 0xbf870114    ; 00884: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550009, 0x03fe1305, 0x00007fff    ; 00888: v_add3_u32 v9, v5, v9, 0x7fff
    dd 0x360606ff, 0xffff0000    ; 00894: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0xbe8100ff, 0xffff0000    ; 0089c: s_mov_b32 s1, 0xffff0000
    dd 0xbf870481    ; 008a4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf252104, 0x00030001, 0x02400203    ; 008a8: v_dual_cndmask_b32 v3, v4, v3, s0 :: v_dual_bitop2_b32 v2, s1, v2 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 008b4: s_mov_b32 s1, 0xffff0000
    dd 0xbf870481    ; 008bc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf252101, 0x00020001, 0x09400902    ; 008c0: v_dual_cndmask_b32 v2, v1, v2, s0 :: v_dual_bitop2_b32 v9, s1, v9 bitop3:0x40
    dd 0xd6550001, 0x03fe1507, 0x00007fff    ; 008cc: v_add3_u32 v1, v7, v10, 0x7fff
    dd 0xbf870002    ; 008d8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf243105, 0x00090103, 0x09000304    ; 008dc: v_dual_cndmask_b32 v4, v5, v9, s0 :: v_dual_mul_f32 v9, v3, v3
    dd 0xbe8100ff, 0xffff0000    ; 008e8: s_mov_b32 s1, 0xffff0000
    dd 0xbf870482    ; 008f0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf0d2102, 0x00020001, 0x01400105    ; 008f4: v_dual_mul_f32 v5, v2, v2 :: v_dual_bitop2_b32 v1, s1, v1 bitop3:0x40
    dd 0xbf870111    ; 00900: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc8c80904, 0x0a081305    ; 00904: v_dual_mul_f32 v10, v4, v4 :: v_dual_add_f32 v9, v5, v9
    dd 0xd5010005, 0x00020307    ; 0090c: v_cndmask_b32_e64 v5, v7, v1, s0
    dd 0xbf870112    ; 00914: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06021509    ; 00918: v_add_f32_e32 v1, v9, v10
    dd 0x100e0b05    ; 0091c: v_mul_f32_e32 v7, v5, v5
    dd 0xbf870001    ; 00920: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06020f01    ; 00924: v_add_f32_e32 v1, v1, v7
    dd 0xbfa00354    ; 00928: s_branch 852
    dd 0xbfc70000    ; 0092c: s_wait_kmcnt 0x0
    dd 0xbf02c10e    ; 00930: s_cmp_gt_i32 s14, -1
    dd 0x7e120280    ; 00934: v_mov_b32_e32 v9, 0
    dd 0x981480c1    ; 00938: s_cselect_b32 s20, -1, 0
    dd 0x86009f0e    ; 0093c: s_ashr_i32 s0, s14, 31
    dd 0xbe810080    ; 00940: s_mov_b32 s1, 0
    dd 0x8d000e00    ; 00944: s_xor_b32 s0, s0, s14
    dd 0xbe9500c1    ; 00948: s_mov_b32 s21, -1
    dd 0x84808900    ; 0094c: s_lshl_b64 s[0:1], s[0:1], 9
    dd 0xbf07801f    ; 00950: s_cmp_lg_u32 s31, 0
    dd 0x50041000    ; 00954: v_add_nc_u64_e32 v[2:3], s[0:1], v[8:9]
    dd 0x980f80c1    ; 00958: s_cselect_b32 s15, -1, 0
    dd 0xbf078024    ; 0095c: s_cmp_lg_u32 s36, 0
    dd 0x980e80c1    ; 00960: s_cselect_b32 s14, -1, 0
    dd 0x8b6a147e    ; 00964: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa3002f    ; 00968: s_cbranch_vccz 47
    dd 0x8b157e0f    ; 0096c: s_and_b32 s21, s15, exec_lo
    dd 0x98158081    ; 00970: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00974: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00978: s_cmp_lg_u32 s21, 1
    dd 0xbfa208bf    ; 0097c: s_cbranch_scc1 2239
    dd 0xd6520004, 0x00110302    ; 00980: v_lshl_add_u64 v[4:5], v[2:3], 1, s[4:5]
    dd 0xbe950080    ; 00988: s_mov_b32 s21, 0
    dd 0xee04807c, 0x00000001, 0x00000004    ; 0098c: global_load_u16 v1, v[4:5], off
    dd 0xbfc00000    ; 00998: s_wait_loadcnt 0x0
    dd 0x30020290    ; 0099c: v_lshlrev_b32_e32 v1, 16, v1
    dd 0x8b157e15    ; 009a0: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 009a4: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 009a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 009ac: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 009b0: s_cbranch_scc1 5
    dd 0xd6520004, 0x00110502    ; 009b4: v_lshl_add_u64 v[4:5], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x00000001, 0x00000004    ; 009bc: global_load_b32 v1, v[4:5], off
    dd 0x8b157e0e    ; 009c8: s_and_b32 s21, s14, exec_lo
    dd 0x98158081    ; 009cc: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 009d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 009d4: s_cmp_lg_u32 s21, 1
    dd 0xbfa208af    ; 009d8: s_cbranch_scc1 2223
    dd 0xd6520004, 0x00190302    ; 009dc: v_lshl_add_u64 v[4:5], v[2:3], 1, s[6:7]
    dd 0xbe950080    ; 009e4: s_mov_b32 s21, 0
    dd 0xee04807c, 0x00000004, 0x00000004    ; 009e8: global_load_u16 v4, v[4:5], off
    dd 0xbfc00000    ; 009f4: s_wait_loadcnt 0x0
    dd 0x30140890    ; 009f8: v_lshlrev_b32_e32 v10, 16, v4
    dd 0x8b157e15    ; 009fc: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 00a00: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00a04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00a08: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 00a0c: s_cbranch_scc1 5
    dd 0xd6520004, 0x00190502    ; 00a10: v_lshl_add_u64 v[4:5], v[2:3], 2, s[6:7]
    dd 0xee05007c, 0x0000000a, 0x00000004    ; 00a18: global_load_b32 v10, v[4:5], off
    dd 0xbe950080    ; 00a24: s_mov_b32 s21, 0
    dd 0xf4000081, 0xf8000004    ; 00a28: s_load_b32 s2, s[2:3], 0x4
    dd 0x8b6a157e    ; 00a30: s_and_b32 vcc_lo, exec_lo, s21
    dd 0xbfa3000b    ; 00a34: s_cbranch_vccz 11
    dd 0x3e040482    ; 00a38: v_lshlrev_b64_e32 v[2:3], 2, v[2:3]
    dd 0xbf870001    ; 00a3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50080408    ; 00a40: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0x5004040a    ; 00a44: v_add_nc_u64_e32 v[2:3], s[10:11], v[2:3]
    dd 0xbfc00000    ; 00a48: s_wait_loadcnt 0x0
    dd 0xee05007c, 0x00000001, 0x00000004    ; 00a4c: global_load_b32 v1, v[4:5], off
    dd 0xee05007c, 0x0000000a, 0x00000002    ; 00a58: global_load_b32 v10, v[2:3], off
    dd 0xbfc70000    ; 00a64: s_wait_kmcnt 0x0
    dd 0x86039f02    ; 00a68: s_ashr_i32 s3, s2, 31
    dd 0xbf8704d9    ; 00a6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x84828902    ; 00a70: s_lshl_b64 s[2:3], s[2:3], 9
    dd 0x8b157e0f    ; 00a74: s_and_b32 s21, s15, exec_lo
    dd 0xbfc50000    ; 00a78: s_wait_xcnt 0x0
    dd 0x50041002    ; 00a7c: v_add_nc_u64_e32 v[2:3], s[2:3], v[8:9]
    dd 0x98158081    ; 00a80: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 00a84: s_cmp_lg_u32 s21, 1
    dd 0xbfa20844    ; 00a88: s_cbranch_scc1 2116
    dd 0xbf870001    ; 00a8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520004, 0x00110302    ; 00a90: v_lshl_add_u64 v[4:5], v[2:3], 1, s[4:5]
    dd 0xbe950080    ; 00a98: s_mov_b32 s21, 0
    dd 0xee04807c, 0x00000004, 0x00000004    ; 00a9c: global_load_u16 v4, v[4:5], off
    dd 0xbfc00000    ; 00aa8: s_wait_loadcnt 0x0
    dd 0x300e0890    ; 00aac: v_lshlrev_b32_e32 v7, 16, v4
    dd 0x8b157e15    ; 00ab0: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 00ab4: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00ab8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00abc: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 00ac0: s_cbranch_scc1 5
    dd 0xd6520004, 0x00110502    ; 00ac4: v_lshl_add_u64 v[4:5], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x00000007, 0x00000004    ; 00acc: global_load_b32 v7, v[4:5], off
    dd 0x8b157e0e    ; 00ad8: s_and_b32 s21, s14, exec_lo
    dd 0x98158081    ; 00adc: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00ae0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00ae4: s_cmp_lg_u32 s21, 1
    dd 0xbfa20833    ; 00ae8: s_cbranch_scc1 2099
    dd 0xd6520004, 0x00190302    ; 00aec: v_lshl_add_u64 v[4:5], v[2:3], 1, s[6:7]
    dd 0xbe950080    ; 00af4: s_mov_b32 s21, 0
    dd 0xee04807c, 0x00000004, 0x00000004    ; 00af8: global_load_u16 v4, v[4:5], off
    dd 0xbfc00000    ; 00b04: s_wait_loadcnt 0x0
    dd 0x30180890    ; 00b08: v_lshlrev_b32_e32 v12, 16, v4
    dd 0x8b157e15    ; 00b0c: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 00b10: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00b14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00b18: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 00b1c: s_cbranch_scc1 5
    dd 0xd6520002, 0x00190502    ; 00b20: v_lshl_add_u64 v[2:3], v[2:3], 2, s[6:7]
    dd 0xee05007c, 0x0000000c, 0x00000002    ; 00b28: global_load_b32 v12, v[2:3], off
    dd 0xbfc50000    ; 00b34: s_wait_xcnt 0x0
    dd 0xca200080, 0x030210ff, 0x00000080    ; 00b38: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, 0x80, v8
    dd 0x8b15147e    ; 00b44: s_and_b32 s21, exec_lo, s20
    dd 0x98158081    ; 00b48: s_cselect_b32 s21, 1, 0
    dd 0xbf870099    ; 00b4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf078115    ; 00b50: s_cmp_lg_u32 s21, 1
    dd 0x50080400    ; 00b54: v_add_nc_u64_e32 v[4:5], s[0:1], v[2:3]
    dd 0xbfa20030    ; 00b58: s_cbranch_scc1 48
    dd 0x8b157e0f    ; 00b5c: s_and_b32 s21, s15, exec_lo
    dd 0x98158081    ; 00b60: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00b64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00b68: s_cmp_lg_u32 s21, 1
    dd 0xbfa20851    ; 00b6c: s_cbranch_scc1 2129
    dd 0xd652000e, 0x00110304    ; 00b70: v_lshl_add_u64 v[14:15], v[4:5], 1, s[4:5]
    dd 0xbe950080    ; 00b78: s_mov_b32 s21, 0
    dd 0xee04807c, 0x00000009, 0x0000000e    ; 00b7c: global_load_u16 v9, v[14:15], off
    dd 0xbfc00000    ; 00b88: s_wait_loadcnt 0x0
    dd 0x30121290    ; 00b8c: v_lshlrev_b32_e32 v9, 16, v9
    dd 0x8b157e15    ; 00b90: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 00b94: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00b98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00b9c: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 00ba0: s_cbranch_scc1 5
    dd 0xd652000e, 0x00110504    ; 00ba4: v_lshl_add_u64 v[14:15], v[4:5], 2, s[4:5]
    dd 0xee05007c, 0x00000009, 0x0000000e    ; 00bac: global_load_b32 v9, v[14:15], off
    dd 0x8b157e0e    ; 00bb8: s_and_b32 s21, s14, exec_lo
    dd 0x98158081    ; 00bbc: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00bc0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00bc4: s_cmp_lg_u32 s21, 1
    dd 0xbfa20841    ; 00bc8: s_cbranch_scc1 2113
    dd 0xd652000e, 0x00190304    ; 00bcc: v_lshl_add_u64 v[14:15], v[4:5], 1, s[6:7]
    dd 0xbe950080    ; 00bd4: s_mov_b32 s21, 0
    dd 0xee04807c, 0x0000000b, 0x0000000e    ; 00bd8: global_load_u16 v11, v[14:15], off
    dd 0xbfc00000    ; 00be4: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 00be8: s_wait_xcnt 0x0
    dd 0x301c1690    ; 00bec: v_lshlrev_b32_e32 v14, 16, v11
    dd 0x8b157e15    ; 00bf0: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 00bf4: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00bf8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00bfc: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 00c00: s_cbranch_scc1 5
    dd 0xd652000e, 0x00190504    ; 00c04: v_lshl_add_u64 v[14:15], v[4:5], 2, s[6:7]
    dd 0xee05007c, 0x0000000e, 0x0000000e    ; 00c0c: global_load_b32 v14, v[14:15], off
    dd 0xbfa0000c    ; 00c18: s_branch 12
    dd 0xbfa5000b    ; 00c1c: s_cbranch_execz 11
    dd 0xbf870091    ; 00c20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3e080882    ; 00c24: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0x50200808    ; 00c28: v_add_nc_u64_e32 v[16:17], s[8:9], v[4:5]
    dd 0x5008080a    ; 00c2c: v_add_nc_u64_e32 v[4:5], s[10:11], v[4:5]
    dd 0xbfc00000    ; 00c30: s_wait_loadcnt 0x0
    dd 0xee05007c, 0x00000009, 0x00000010    ; 00c34: global_load_b32 v9, v[16:17], off
    dd 0xee05007c, 0x0000000e, 0x00000004    ; 00c40: global_load_b32 v14, v[4:5], off
    dd 0x50040402    ; 00c4c: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0x8b157e0f    ; 00c50: s_and_b32 s21, s15, exec_lo
    dd 0x98158081    ; 00c54: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00c58: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00c5c: s_cmp_lg_u32 s21, 1
    dd 0xbfa207dc    ; 00c60: s_cbranch_scc1 2012
    dd 0xbf870001    ; 00c64: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520004, 0x00110302    ; 00c68: v_lshl_add_u64 v[4:5], v[2:3], 1, s[4:5]
    dd 0xbe950080    ; 00c70: s_mov_b32 s21, 0
    dd 0xee04807c, 0x00000004, 0x00000004    ; 00c74: global_load_u16 v4, v[4:5], off
    dd 0xbfc00000    ; 00c80: s_wait_loadcnt 0x0
    dd 0x301a0890    ; 00c84: v_lshlrev_b32_e32 v13, 16, v4
    dd 0x8b157e15    ; 00c88: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 00c8c: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00c90: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00c94: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 00c98: s_cbranch_scc1 5
    dd 0xd6520004, 0x00110502    ; 00c9c: v_lshl_add_u64 v[4:5], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x0000000d, 0x00000004    ; 00ca4: global_load_b32 v13, v[4:5], off
    dd 0x8b157e0e    ; 00cb0: s_and_b32 s21, s14, exec_lo
    dd 0x98158081    ; 00cb4: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00cb8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00cbc: s_cmp_lg_u32 s21, 1
    dd 0xbfa207cb    ; 00cc0: s_cbranch_scc1 1995
    dd 0xd6520004, 0x00190302    ; 00cc4: v_lshl_add_u64 v[4:5], v[2:3], 1, s[6:7]
    dd 0xbe950080    ; 00ccc: s_mov_b32 s21, 0
    dd 0xee04807c, 0x00000004, 0x00000004    ; 00cd0: global_load_u16 v4, v[4:5], off
    dd 0xbfc00000    ; 00cdc: s_wait_loadcnt 0x0
    dd 0x30200890    ; 00ce0: v_lshlrev_b32_e32 v16, 16, v4
    dd 0x8b157e15    ; 00ce4: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 00ce8: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00cec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00cf0: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 00cf4: s_cbranch_scc1 5
    dd 0xd6520002, 0x00190502    ; 00cf8: v_lshl_add_u64 v[2:3], v[2:3], 2, s[6:7]
    dd 0xee05007c, 0x00000010, 0x00000002    ; 00d00: global_load_b32 v16, v[2:3], off
    dd 0xbfc50000    ; 00d0c: s_wait_xcnt 0x0
    dd 0xca200080, 0x030210ff, 0x00000100    ; 00d10: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, 0x100, v8
    dd 0x8b15147e    ; 00d1c: s_and_b32 s21, exec_lo, s20
    dd 0x98158081    ; 00d20: s_cselect_b32 s21, 1, 0
    dd 0xbf870099    ; 00d24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf078115    ; 00d28: s_cmp_lg_u32 s21, 1
    dd 0x50080400    ; 00d2c: v_add_nc_u64_e32 v[4:5], s[0:1], v[2:3]
    dd 0xbfa2002f    ; 00d30: s_cbranch_scc1 47
    dd 0x8b157e0f    ; 00d34: s_and_b32 s21, s15, exec_lo
    dd 0x98158081    ; 00d38: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00d3c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00d40: s_cmp_lg_u32 s21, 1
    dd 0xbfa207e9    ; 00d44: s_cbranch_scc1 2025
    dd 0xd6520012, 0x00110304    ; 00d48: v_lshl_add_u64 v[18:19], v[4:5], 1, s[4:5]
    dd 0xbe950080    ; 00d50: s_mov_b32 s21, 0
    dd 0xee04807c, 0x0000000b, 0x00000012    ; 00d54: global_load_u16 v11, v[18:19], off
    dd 0xbfc00000    ; 00d60: s_wait_loadcnt 0x0
    dd 0x30161690    ; 00d64: v_lshlrev_b32_e32 v11, 16, v11
    dd 0x8b157e15    ; 00d68: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 00d6c: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00d70: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00d74: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 00d78: s_cbranch_scc1 5
    dd 0xd6520012, 0x00110504    ; 00d7c: v_lshl_add_u64 v[18:19], v[4:5], 2, s[4:5]
    dd 0xee05007c, 0x0000000b, 0x00000012    ; 00d84: global_load_b32 v11, v[18:19], off
    dd 0x8b157e0e    ; 00d90: s_and_b32 s21, s14, exec_lo
    dd 0x98158081    ; 00d94: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00d98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00d9c: s_cmp_lg_u32 s21, 1
    dd 0xbfa207d9    ; 00da0: s_cbranch_scc1 2009
    dd 0xd6520012, 0x00190304    ; 00da4: v_lshl_add_u64 v[18:19], v[4:5], 1, s[6:7]
    dd 0xbe950080    ; 00dac: s_mov_b32 s21, 0
    dd 0xee04807c, 0x0000000f, 0x00000012    ; 00db0: global_load_u16 v15, v[18:19], off
    dd 0xbfc00000    ; 00dbc: s_wait_loadcnt 0x0
    dd 0x30221e90    ; 00dc0: v_lshlrev_b32_e32 v17, 16, v15
    dd 0x8b157e15    ; 00dc4: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 00dc8: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00dcc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00dd0: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 00dd4: s_cbranch_scc1 5
    dd 0xd6520012, 0x00190504    ; 00dd8: v_lshl_add_u64 v[18:19], v[4:5], 2, s[6:7]
    dd 0xee05007c, 0x00000011, 0x00000012    ; 00de0: global_load_b32 v17, v[18:19], off
    dd 0xbfa0000c    ; 00dec: s_branch 12
    dd 0xbfa5000b    ; 00df0: s_cbranch_execz 11
    dd 0xbf870091    ; 00df4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3e080882    ; 00df8: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0x50240808    ; 00dfc: v_add_nc_u64_e32 v[18:19], s[8:9], v[4:5]
    dd 0x5008080a    ; 00e00: v_add_nc_u64_e32 v[4:5], s[10:11], v[4:5]
    dd 0xbfc00000    ; 00e04: s_wait_loadcnt 0x0
    dd 0xee05007c, 0x0000000b, 0x00000012    ; 00e08: global_load_b32 v11, v[18:19], off
    dd 0xee05007c, 0x00000011, 0x00000004    ; 00e14: global_load_b32 v17, v[4:5], off
    dd 0x50040402    ; 00e20: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0x8b157e0f    ; 00e24: s_and_b32 s21, s15, exec_lo
    dd 0x98158081    ; 00e28: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00e2c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00e30: s_cmp_lg_u32 s21, 1
    dd 0xbfa20775    ; 00e34: s_cbranch_scc1 1909
    dd 0xbf870001    ; 00e38: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520004, 0x00110302    ; 00e3c: v_lshl_add_u64 v[4:5], v[2:3], 1, s[4:5]
    dd 0xbe950080    ; 00e44: s_mov_b32 s21, 0
    dd 0xee04807c, 0x00000004, 0x00000004    ; 00e48: global_load_u16 v4, v[4:5], off
    dd 0xbfc00000    ; 00e54: s_wait_loadcnt 0x0
    dd 0x301e0890    ; 00e58: v_lshlrev_b32_e32 v15, 16, v4
    dd 0x8b157e15    ; 00e5c: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 00e60: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00e64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00e68: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 00e6c: s_cbranch_scc1 5
    dd 0xd6520004, 0x00110502    ; 00e70: v_lshl_add_u64 v[4:5], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x0000000f, 0x00000004    ; 00e78: global_load_b32 v15, v[4:5], off
    dd 0x8b157e0e    ; 00e84: s_and_b32 s21, s14, exec_lo
    dd 0x98158081    ; 00e88: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00e8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00e90: s_cmp_lg_u32 s21, 1
    dd 0xbfa20764    ; 00e94: s_cbranch_scc1 1892
    dd 0xd6520004, 0x00190302    ; 00e98: v_lshl_add_u64 v[4:5], v[2:3], 1, s[6:7]
    dd 0xbe950080    ; 00ea0: s_mov_b32 s21, 0
    dd 0xee04807c, 0x00000004, 0x00000004    ; 00ea4: global_load_u16 v4, v[4:5], off
    dd 0xbfc00000    ; 00eb0: s_wait_loadcnt 0x0
    dd 0x30240890    ; 00eb4: v_lshlrev_b32_e32 v18, 16, v4
    dd 0x8b157e15    ; 00eb8: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 00ebc: s_cselect_b32 s21, 1, 0
    dd 0xbf870009    ; 00ec0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078115    ; 00ec4: s_cmp_lg_u32 s21, 1
    dd 0xbfa20005    ; 00ec8: s_cbranch_scc1 5
    dd 0xd6520002, 0x00190502    ; 00ecc: v_lshl_add_u64 v[2:3], v[2:3], 2, s[6:7]
    dd 0xee05007c, 0x00000012, 0x00000002    ; 00ed4: global_load_b32 v18, v[2:3], off
    dd 0xbfc50000    ; 00ee0: s_wait_xcnt 0x0
    dd 0xca200080, 0x030210ff, 0x00000180    ; 00ee4: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, 0x180, v8
    dd 0xbf8704b1    ; 00ef0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x50080400    ; 00ef4: v_add_nc_u64_e32 v[4:5], s[0:1], v[2:3]
    dd 0x8b00147e    ; 00ef8: s_and_b32 s0, exec_lo, s20
    dd 0x98008081    ; 00efc: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00f00: s_cmp_lg_u32 s0, 1
    dd 0xbfa2002f    ; 00f04: s_cbranch_scc1 47
    dd 0x8b007e0f    ; 00f08: s_and_b32 s0, s15, exec_lo
    dd 0x98008081    ; 00f0c: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 00f10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 00f14: s_cmp_lg_u32 s0, 1
    dd 0xbfa20782    ; 00f18: s_cbranch_scc1 1922
    dd 0xd6520014, 0x00110304    ; 00f1c: v_lshl_add_u64 v[20:21], v[4:5], 1, s[4:5]
    dd 0xbe800080    ; 00f24: s_mov_b32 s0, 0
    dd 0xee04807c, 0x00000008, 0x00000014    ; 00f28: global_load_u16 v8, v[20:21], off
    dd 0xbfc00000    ; 00f34: s_wait_loadcnt 0x0
    dd 0x30101090    ; 00f38: v_lshlrev_b32_e32 v8, 16, v8
    dd 0x8b007e00    ; 00f3c: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 00f40: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 00f44: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 00f48: s_cmp_lg_u32 s0, 1
    dd 0xbfa20005    ; 00f4c: s_cbranch_scc1 5
    dd 0xd6520014, 0x00110504    ; 00f50: v_lshl_add_u64 v[20:21], v[4:5], 2, s[4:5]
    dd 0xee05007c, 0x00000008, 0x00000014    ; 00f58: global_load_b32 v8, v[20:21], off
    dd 0x8b007e0e    ; 00f64: s_and_b32 s0, s14, exec_lo
    dd 0x98008081    ; 00f68: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 00f6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 00f70: s_cmp_lg_u32 s0, 1
    dd 0xbfa20772    ; 00f74: s_cbranch_scc1 1906
    dd 0xd6520014, 0x00190304    ; 00f78: v_lshl_add_u64 v[20:21], v[4:5], 1, s[6:7]
    dd 0xbe800080    ; 00f80: s_mov_b32 s0, 0
    dd 0xee04807c, 0x00000013, 0x00000014    ; 00f84: global_load_u16 v19, v[20:21], off
    dd 0xbfc00000    ; 00f90: s_wait_loadcnt 0x0
    dd 0x30262690    ; 00f94: v_lshlrev_b32_e32 v19, 16, v19
    dd 0x8b007e00    ; 00f98: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 00f9c: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 00fa0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 00fa4: s_cmp_lg_u32 s0, 1
    dd 0xbfa20005    ; 00fa8: s_cbranch_scc1 5
    dd 0xd6520014, 0x00190504    ; 00fac: v_lshl_add_u64 v[20:21], v[4:5], 2, s[6:7]
    dd 0xee05007c, 0x00000013, 0x00000014    ; 00fb4: global_load_b32 v19, v[20:21], off
    dd 0xbfa0000c    ; 00fc0: s_branch 12
    dd 0xbfa5000b    ; 00fc4: s_cbranch_execz 11
    dd 0x3e080882    ; 00fc8: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf870001    ; 00fcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50280808    ; 00fd0: v_add_nc_u64_e32 v[20:21], s[8:9], v[4:5]
    dd 0x5008080a    ; 00fd4: v_add_nc_u64_e32 v[4:5], s[10:11], v[4:5]
    dd 0xbfc00000    ; 00fd8: s_wait_loadcnt 0x0
    dd 0xee05007c, 0x00000008, 0x00000014    ; 00fdc: global_load_b32 v8, v[20:21], off
    dd 0xee05007c, 0x00000013, 0x00000004    ; 00fe8: global_load_b32 v19, v[4:5], off
    dd 0x50040402    ; 00ff4: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0x8b007e0f    ; 00ff8: s_and_b32 s0, s15, exec_lo
    dd 0x98008081    ; 00ffc: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 01000: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 01004: s_cmp_lg_u32 s0, 1
    dd 0xbfa2070e    ; 01008: s_cbranch_scc1 1806
    dd 0xbf870001    ; 0100c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520004, 0x00110302    ; 01010: v_lshl_add_u64 v[4:5], v[2:3], 1, s[4:5]
    dd 0xbe800080    ; 01018: s_mov_b32 s0, 0
    dd 0xee04807c, 0x00000004, 0x00000004    ; 0101c: global_load_u16 v4, v[4:5], off
    dd 0xbfc00000    ; 01028: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 0102c: s_wait_xcnt 0x0
    dd 0x30080890    ; 01030: v_lshlrev_b32_e32 v4, 16, v4
    dd 0x8b007e00    ; 01034: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 01038: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 0103c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 01040: s_cmp_lg_u32 s0, 1
    dd 0xbfa20005    ; 01044: s_cbranch_scc1 5
    dd 0xd6520004, 0x00110502    ; 01048: v_lshl_add_u64 v[4:5], v[2:3], 2, s[4:5]
    dd 0xee05007c, 0x00000004, 0x00000004    ; 01050: global_load_b32 v4, v[4:5], off
    dd 0x8b007e0e    ; 0105c: s_and_b32 s0, s14, exec_lo
    dd 0x98008081    ; 01060: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 01064: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 01068: s_cmp_lg_u32 s0, 1
    dd 0xbfa206fc    ; 0106c: s_cbranch_scc1 1788
    dd 0xd6520014, 0x00190302    ; 01070: v_lshl_add_u64 v[20:21], v[2:3], 1, s[6:7]
    dd 0xbe800080    ; 01078: s_mov_b32 s0, 0
    dd 0xee04807c, 0x00000005, 0x00000014    ; 0107c: global_load_u16 v5, v[20:21], off
    dd 0xbfc00000    ; 01088: s_wait_loadcnt 0x0
    dd 0x300a0a90    ; 0108c: v_lshlrev_b32_e32 v5, 16, v5
    dd 0x8b007e00    ; 01090: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 01094: s_cselect_b32 s0, 1, 0
    dd 0xbf870009    ; 01098: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078100    ; 0109c: s_cmp_lg_u32 s0, 1
    dd 0xbfa20005    ; 010a0: s_cbranch_scc1 5
    dd 0xd6520002, 0x00190502    ; 010a4: v_lshl_add_u64 v[2:3], v[2:3], 2, s[6:7]
    dd 0xee05007c, 0x00000005, 0x00000002    ; 010ac: global_load_b32 v5, v[2:3], off
    dd 0xbfc00000    ; 010b8: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 010bc: s_wait_xcnt 0x0
    dd 0x2c04190a    ; 010c0: v_max_num_f32_e32 v2, v10, v12
    dd 0x2c06210e    ; 010c4: v_max_num_f32_e32 v3, v14, v16
    dd 0xbf870112    ; 010c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf14510a, 0x0002010c, 0x0200020a    ; 010cc: v_dual_sub_f32 v10, v10, v2 :: v_dual_sub_f32 v2, v12, v2
    dd 0xc94a070e, 0x0e020710    ; 010d8: v_dual_sub_f32 v14, v14, v3 :: v_dual_sub_f32 v3, v16, v3
    dd 0x2c182511    ; 010e0: v_max_num_f32_e32 v12, v17, v18
    dd 0xbf870213    ; 010e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x102814ff, 0x3fb8aa3b    ; 010e8: v_mul_f32_e32 v20, 0x3fb8aa3b, v10
    dd 0x102004ff, 0x3fb8aa3b    ; 010f0: v_mul_f32_e32 v16, 0x3fb8aa3b, v2
    dd 0xbf870214    ; 010f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xc8c61cff, 0x151a06ff, 0x3fb8aa3b    ; 010fc: v_dual_mul_f32 v21, 0x3fb8aa3b, v14 :: v_dual_mul_f32 v26, 0x3fb8aa3b, v3
    dd 0x08221911    ; 01108: v_sub_f32_e32 v17, v17, v12
    dd 0xbf870004    ; 0110c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6130016, 0x8451ff0a, 0x3fb8aa3b    ; 01110: v_fma_f32 v22, v10, 0x3fb8aa3b, -v20
    dd 0x7e2e4714    ; 0111c: v_rndne_f32_e32 v23, v20
    dd 0xd6130018, 0x8441ff02, 0x3fb8aa3b    ; 01120: v_fma_f32 v24, v2, 0x3fb8aa3b, -v16
    dd 0x7e324710    ; 0112c: v_rndne_f32_e32 v25, v16
    dd 0x7e384715    ; 01130: v_rndne_f32_e32 v28, v21
    dd 0xbe8000ff, 0x32a5705f    ; 01134: s_mov_b32 s0, 0x32a5705f
    dd 0xbf8704a9    ; 0113c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf005000, 0x000a0114, 0x14001716    ; 01140: v_dual_fmac_f32 v22, s0, v10 :: v_dual_sub_f32 v20, v20, v23
    dd 0xbe8000ff, 0x32a5705f    ; 0114c: s_mov_b32 s0, 0x32a5705f
    dd 0xcf005000, 0x00020110, 0x10001918    ; 01154: v_dual_fmac_f32 v24, s0, v2 :: v_dual_sub_f32 v16, v16, v25
    dd 0xd613001b, 0x8455ff0e, 0x3fb8aa3b    ; 01160: v_fma_f32 v27, v14, 0x3fb8aa3b, -v21
    dd 0xbf8701a3    ; 0116c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc9483915, 0x15142d14    ; 01170: v_dual_sub_f32 v21, v21, v28 :: v_dual_add_f32 v20, v20, v22
    dd 0x7e2e1117    ; 01178: v_cvt_i32_f32_e32 v23, v23
    dd 0xc9003110, 0x101a1cff, 0x32a5705f    ; 0117c: v_dual_add_f32 v16, v16, v24 :: v_dual_fmac_f32 v27, 0x32a5705f, v14
    dd 0xd6130016, 0x8469ff03, 0x3fb8aa3b    ; 01188: v_fma_f32 v22, v3, 0x3fb8aa3b, -v26
    dd 0xbf8701a4    ; 01194: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e284b14    ; 01198: v_exp_f32_e32 v20, v20
    dd 0x7e321119    ; 0119c: v_cvt_i32_f32_e32 v25, v25
    dd 0x7e204b10    ; 011a0: v_exp_f32_e32 v16, v16
    dd 0x7c3614ff, 0xc2ce8ed0    ; 011a4: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v10
    dd 0x7e30471a    ; 011ac: v_rndne_f32_e32 v24, v26
    dd 0x062a3715    ; 011b0: v_add_f32_e32 v21, v21, v27
    dd 0x7e38111c    ; 011b4: v_cvt_i32_f32_e32 v28, v28
    dd 0xbf8702a6    ; 011b8: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0xd71c0014, 0x02022f14    ; 011bc: v_ldexp_f32 v20, v20, v23
    dd 0x562c06ff, 0x32a5705f    ; 011c4: v_fmac_f32_e32 v22, 0x32a5705f, v3
    dd 0xd71c0010, 0x02023310    ; 011cc: v_ldexp_f32 v16, v16, v25
    dd 0x082e311a    ; 011d4: v_sub_f32_e32 v23, v26, v24
    dd 0x7e2a4b15    ; 011d8: v_exp_f32_e32 v21, v21
    dd 0x02282880    ; 011dc: v_cndmask_b32_e32 v20, 0, v20, vcc_lo
    dd 0x7c3604ff, 0xc2ce8ed0    ; 011e0: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v2
    dd 0xbf870223    ; 011e8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf109117, 0x00160080, 0x106a1016    ; 011ec: v_dual_add_f32 v22, v23, v22 :: v_dual_cndmask_b32 v16, 0, v16, vcc_lo
    dd 0x7c3c14ff, 0x42b17218    ; 011f8: v_cmp_nlt_f32_e32 vcc_lo, 0x42b17218, v10
    dd 0x021428ff, 0x7f800000    ; 01200: v_cndmask_b32_e32 v10, 0x7f800000, v20, vcc_lo
    dd 0x7c3c04ff, 0x42b17218    ; 01208: v_cmp_nlt_f32_e32 vcc_lo, 0x42b17218, v2
    dd 0x7e281118    ; 01210: v_cvt_i32_f32_e32 v20, v24
    dd 0x020420ff, 0x7f800000    ; 01214: v_cndmask_b32_e32 v2, 0x7f800000, v16, vcc_lo
    dd 0x7c361cff, 0xc2ce8ed0    ; 0121c: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v14
    dd 0x08181912    ; 01224: v_sub_f32_e32 v12, v18, v12
    dd 0xd71c0012, 0x02023915    ; 01228: v_ldexp_f32 v18, v21, v28
    dd 0x7e204b16    ; 01230: v_exp_f32_e32 v16, v22
    dd 0x100e0507    ; 01234: v_mul_f32_e32 v7, v7, v2
    dd 0x10021501    ; 01238: v_mul_f32_e32 v1, v1, v10
    dd 0x0604050a    ; 0123c: v_add_f32_e32 v2, v10, v2
    dd 0x02242480    ; 01240: v_cndmask_b32_e32 v18, 0, v18, vcc_lo
    dd 0x7c3c1cff, 0x42b17218    ; 01244: v_cmp_nlt_f32_e32 vcc_lo, 0x42b17218, v14
    dd 0xbf870294    ; 0124c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x06020f01    ; 01250: v_add_f32_e32 v1, v1, v7
    dd 0xd71c000a, 0x02022910    ; 01254: v_ldexp_f32 v10, v16, v20
    dd 0xbf8701d4    ; 0125c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x021c24ff, 0x7f800000    ; 01260: v_cndmask_b32_e32 v14, 0x7f800000, v18, vcc_lo
    dd 0x7c3606ff, 0xc2ce8ed0    ; 01268: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v3
    dd 0x100e22ff, 0x3fb8aa3b    ; 01270: v_mul_f32_e32 v7, 0x3fb8aa3b, v17
    dd 0xd6fc7c10, 0x04060502    ; 01278: v_div_scale_f32 v16, null, v2, v2, v1
    dd 0x02141480    ; 01280: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0xd6130012, 0x841dff11, 0x3fb8aa3b    ; 01284: v_fma_f32 v18, v17, 0x3fb8aa3b, -v7
    dd 0x7e284707    ; 01290: v_rndne_f32_e32 v20, v7
    dd 0x7c3c06ff, 0x42b17218    ; 01294: v_cmp_nlt_f32_e32 vcc_lo, 0x42b17218, v3
    dd 0xbf8704a2    ; 0129c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x080e2907    ; 012a0: v_sub_f32_e32 v7, v7, v20
    dd 0xbe8000ff, 0x3fb8aa3b    ; 012a4: s_mov_b32 s0, 0x3fb8aa3b
    dd 0xcf0c3000, 0x000c0109, 0x09000e15    ; 012ac: v_dual_mul_f32 v21, s0, v12 :: v_dual_mul_f32 v9, v9, v14
    dd 0x020614ff, 0x7f800000    ; 012b8: v_cndmask_b32_e32 v3, 0x7f800000, v10, vcc_lo
    dd 0x562422ff, 0x32a5705f    ; 012c0: v_fmac_f32_e32 v18, 0x32a5705f, v17
    dd 0x7c3622ff, 0xc2ce8ed0    ; 012c8: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v17
    dd 0xbf870224    ; 012d0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd613000a, 0x8455ff0c, 0x3fb8aa3b    ; 012d4: v_fma_f32 v10, v12, 0x3fb8aa3b, -v21
    dd 0x7e2c4715    ; 012e0: v_rndne_f32_e32 v22, v21
    dd 0x060e2507    ; 012e4: v_add_f32_e32 v7, v7, v18
    dd 0xca860b13, 0x120c070d    ; 012e8: v_dual_max_num_f32 v18, v19, v5 :: v_dual_mul_f32 v13, v13, v3
    dd 0xbf870223    ; 012f0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xc80a18ff, 0x0a142d15, 0x32a5705f    ; 012f4: v_dual_fmac_f32 v10, 0x32a5705f, v12 :: v_dual_sub_f32 v21, v21, v22
    dd 0x0606070e    ; 01300: v_add_f32_e32 v3, v14, v3
    dd 0x7e0e4b07    ; 01304: v_exp_f32_e32 v7, v7
    dd 0xbf870193    ; 01308: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf105109, 0x000d0113, 0x0d001209    ; 0130c: v_dual_add_f32 v9, v9, v13 :: v_dual_sub_f32 v13, v19, v18
    dd 0x06141515    ; 01318: v_add_f32_e32 v10, v21, v10
    dd 0x7e1c1114    ; 0131c: v_cvt_i32_f32_e32 v14, v20
    dd 0xbf870193    ; 01320: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x10261aff, 0x3fb8aa3b    ; 01324: v_mul_f32_e32 v19, 0x3fb8aa3b, v13
    dd 0x7e144b0a    ; 0132c: v_exp_f32_e32 v10, v10
    dd 0xbf870106    ; 01330: s_delay_alu instid0(TRANS32_DEP_2) | instid1(VALU_DEP_2)
    dd 0xd71c0007, 0x02021d07    ; 01334: v_ldexp_f32 v7, v7, v14
    dd 0x7e1c1116    ; 0133c: v_cvt_i32_f32_e32 v14, v22
    dd 0xbf8702c3    ; 01340: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(TRANS32_DEP_1)
    dd 0xd6130015, 0x844dff0d, 0x3fb8aa3b    ; 01344: v_fma_f32 v21, v13, 0x3fb8aa3b, -v19
    dd 0x080a2505    ; 01350: v_sub_f32_e32 v5, v5, v18
    dd 0x7e2c4713    ; 01354: v_rndne_f32_e32 v22, v19
    dd 0xd6fc7c12, 0x04260703    ; 01358: v_div_scale_f32 v18, null, v3, v3, v9
    dd 0xd71c000a, 0x02021d0a    ; 01360: v_ldexp_f32 v10, v10, v14
    dd 0x562a1aff, 0x32a5705f    ; 01368: v_fmac_f32_e32 v21, 0x32a5705f, v13
    dd 0x10280aff, 0x3fb8aa3b    ; 01370: v_mul_f32_e32 v20, 0x3fb8aa3b, v5
    dd 0xc9522d13, 0x0e060e80    ; 01378: v_dual_sub_f32 v14, v19, v22 :: v_dual_cndmask_b32 v7, 0, v7
    dd 0x7c3618ff, 0xc2ce8ed0    ; 01380: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v12
    dd 0xbf870223    ; 01388: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd6130017, 0x8451ff05, 0x3fb8aa3b    ; 0138c: v_fma_f32 v23, v5, 0x3fb8aa3b, -v20
    dd 0x7e304714    ; 01398: v_rndne_f32_e32 v24, v20
    dd 0x061c2b0e    ; 0139c: v_add_f32_e32 v14, v14, v21
    dd 0xbf870193    ; 013a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x562e0aff, 0x32a5705f    ; 013a4: v_fmac_f32_e32 v23, 0x32a5705f, v5
    dd 0xc9523114, 0x130a1480    ; 013ac: v_dual_sub_f32 v19, v20, v24 :: v_dual_cndmask_b32 v10, 0, v10
    dd 0x7c3c22ff, 0x42b17218    ; 013b4: v_cmp_nlt_f32_e32 vcc_lo, 0x42b17218, v17
    dd 0xbf8701a4    ; 013bc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e1c4b0e    ; 013c0: v_exp_f32_e32 v14, v14
    dd 0x7e221116    ; 013c4: v_cvt_i32_f32_e32 v17, v22
    dd 0x06262f13    ; 013c8: v_add_f32_e32 v19, v19, v23
    dd 0x7e285510    ; 013cc: v_rcp_f32_e32 v20, v16
    dd 0x020e0eff, 0x7f800000    ; 013d0: v_cndmask_b32_e32 v7, 0x7f800000, v7, vcc_lo
    dd 0x7c3c18ff, 0x42b17218    ; 013d8: v_cmp_nlt_f32_e32 vcc_lo, 0x42b17218, v12
    dd 0xbf870003    ; 013e0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e184b13    ; 013e4: v_exp_f32_e32 v12, v19
    dd 0x7e000000    ; 013e8: v_nop
    dd 0x7e261118    ; 013ec: v_cvt_i32_f32_e32 v19, v24
    dd 0xd71c000e, 0x0202230e    ; 013f0: v_ldexp_f32 v14, v14, v17
    dd 0x021414ff, 0x7f800000    ; 013f8: v_cndmask_b32_e32 v10, 0x7f800000, v10, vcc_lo
    dd 0x7c361aff, 0xc2ce8ed0    ; 01400: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v13
    dd 0x10160f0b    ; 01408: v_mul_f32_e32 v11, v11, v7
    dd 0x7e225512    ; 0140c: v_rcp_f32_e32 v17, v18
    dd 0xd71c000c, 0x0202270c    ; 01410: v_ldexp_f32 v12, v12, v19
    dd 0x021c1c80    ; 01418: v_cndmask_b32_e32 v14, 0, v14, vcc_lo
    dd 0x7c360aff, 0xc2ce8ed0    ; 0141c: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v5
    dd 0xbf870123    ; 01424: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xc8d2150f, 0x0f0c1880    ; 01428: v_dual_mul_f32 v15, v15, v10 :: v_dual_cndmask_b32 v12, 0, v12
    dd 0x7c3c1aff, 0x42b17218    ; 01430: v_cmp_nlt_f32_e32 vcc_lo, 0x42b17218, v13
    dd 0x06161f0b    ; 01438: v_add_f32_e32 v11, v11, v15
    dd 0x060e1507    ; 0143c: v_add_f32_e32 v7, v7, v10
    dd 0x02141cff, 0x7f800000    ; 01440: v_cndmask_b32_e32 v10, 0x7f800000, v14, vcc_lo
    dd 0x7c3c0aff, 0x42b17218    ; 01448: v_cmp_nlt_f32_e32 vcc_lo, 0x42b17218, v5
    dd 0xd613000e, 0x23ca2312    ; 01450: v_fma_f32 v14, -v18, v17, 1.0
    dd 0x020a18ff, 0x7f800000    ; 01458: v_cndmask_b32_e32 v5, 0x7f800000, v12, vcc_lo
    dd 0xd6fc7c0d, 0x042e0f07    ; 01460: v_div_scale_f32 v13, null, v7, v7, v11
    dd 0xd613000c, 0x23ca2910    ; 01468: v_fma_f32 v12, -v16, v20, 1.0
    dd 0xbf870194    ; 01470: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xc8c01508, 0x0810230e    ; 01474: v_dual_mul_f32 v8, v8, v10 :: v_dual_fmac_f32 v17, v14, v17
    dd 0x7e1e550d    ; 0147c: v_rcp_f32_e32 v15, v13
    dd 0xbf8702a2    ; 01480: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x5628290c    ; 01484: v_fmac_f32_e32 v20, v12, v20
    dd 0xd6fc6a0c, 0x04060501    ; 01488: v_div_scale_f32 v12, vcc_lo, v1, v2, v1
    dd 0xd6130013, 0x23ca1f0d    ; 01490: v_fma_f32 v19, -v13, v15, 1.0
    dd 0xc8c80b04, 0x04040b0a    ; 01498: v_dual_mul_f32 v4, v4, v5 :: v_dual_add_f32 v5, v10, v5
    dd 0xd6fc000a, 0x04260709    ; 014a0: v_div_scale_f32 v10, s0, v9, v3, v9
    dd 0xbf8701a2    ; 014a8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc8081f13, 0x0f040908    ; 014ac: v_dual_fmac_f32 v15, v19, v15 :: v_dual_add_f32 v4, v8, v4
    dd 0xd6fc0113, 0x042e0f0b    ; 014b4: v_div_scale_f32 v19, s1, v11, v7, v11
    dd 0xcf0c310a, 0x0011010c, 0x08001416    ; 014bc: v_dual_mul_f32 v22, v10, v17 :: v_dual_mul_f32 v8, v12, v20
    dd 0xbf870113    ; 014c8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6fc7c0e, 0x04120b05    ; 014cc: v_div_scale_f32 v14, null, v5, v5, v4
    dd 0xcf0d3113, 0x000f1110, 0x150c0818    ; 014d4: v_dual_mul_f32 v24, v19, v15 :: v_dual_fma_f32 v21, -v16, v8, v12
    dd 0xbf870092    ; 014e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e2e550e    ; 014e4: v_rcp_f32_e32 v23, v14
    dd 0xcf013115, 0x00141112, 0x150a1608    ; 014e8: v_dual_fmac_f32 v8, v21, v20 :: v_dual_fma_f32 v21, -v18, v22, v10
    dd 0xbf870115    ; 014f4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130019, 0x23ca2f0e    ; 014f8: v_fma_f32 v25, -v14, v23, 1.0
    dd 0xcf013115, 0x00111110, 0x0c0c0816    ; 01500: v_dual_fmac_f32 v22, v21, v17 :: v_dual_fma_f32 v12, -v16, v8, v12
    dd 0xd6fc0215, 0x04120b04    ; 0150c: v_div_scale_f32 v21, s2, v4, v5, v4
    dd 0xd6130010, 0x244e310d    ; 01514: v_fma_f32 v16, -v13, v24, v19
    dd 0xbf870213    ; 0151c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf013119, 0x00171112, 0x0a0a1617    ; 01520: v_dual_fmac_f32 v23, v25, v23 :: v_dual_fma_f32 v10, -v18, v22, v10
    dd 0xd6370008, 0x0422290c    ; 0152c: v_div_fmas_f32 v8, v12, v20, v8
    dd 0xbeea0000    ; 01534: s_mov_b32 vcc_lo, s0
    dd 0xbf870112    ; 01538: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd637000a, 0x045a230a    ; 0153c: v_div_fmas_f32 v10, v10, v17, v22
    dd 0xd6270001, 0x04060508    ; 01544: v_div_fixup_f32 v1, v8, v2, v1
    dd 0xbeea0001    ; 0154c: s_mov_b32 vcc_lo, s1
    dd 0xbf870112    ; 01550: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6270003, 0x0426070a    ; 01554: v_div_fixup_f32 v3, v10, v3, v9
    dd 0xd6100008, 0x02052101    ; 0155c: v_bfe_u32 v8, v1, 16, 1
    dd 0xbf870112    ; 01564: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd610000a, 0x02052103    ; 01568: v_bfe_u32 v10, v3, 16, 1
    dd 0xd6550001, 0x03fe1101, 0x00007fff    ; 01570: v_add3_u32 v1, v1, v8, 0x7fff
    dd 0x10182f15    ; 0157c: v_mul_f32_e32 v12, v21, v23
    dd 0x56301f10    ; 01580: v_fmac_f32_e32 v24, v16, v15
    dd 0xbf870194    ; 01584: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6550003, 0x03fe1503, 0x00007fff    ; 01588: v_add3_u32 v3, v3, v10, 0x7fff
    dd 0xd6130010, 0x2456190e    ; 01594: v_fma_f32 v16, -v14, v12, v21
    dd 0xbf870091    ; 0159c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4c010d, 0x13180310, 0x0c001702    ; 015a0: v_dual_fma_f32 v2, -v13, v24, v19 :: v_dual_fmac_f32 v12, v16, v23
    dd 0xd6370002, 0x04621f02    ; 015ac: v_div_fmas_f32 v2, v2, v15, v24
    dd 0xbeea0002    ; 015b4: s_mov_b32 vcc_lo, s2
    dd 0xbf870112    ; 015b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6130009, 0x2456190e    ; 015bc: v_fma_f32 v9, -v14, v12, v21
    dd 0xd6270002, 0x042e0f02    ; 015c4: v_div_fixup_f32 v2, v2, v7, v11
    dd 0xbf870112    ; 015cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6370007, 0x04322f09    ; 015d0: v_div_fmas_f32 v7, v9, v23, v12
    dd 0xd6100008, 0x02052102    ; 015d8: v_bfe_u32 v8, v2, 16, 1
    dd 0xbf870232    ; 015e0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd6270004, 0x04120b07    ; 015e4: v_div_fixup_f32 v4, v7, v5, v4
    dd 0xcc3d1805, 0x9a020301    ; 015ec: v_fma_mix_f32_bf16 v5, v1, v1, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1807, 0x9a020703    ; 015f4: v_fma_mix_f32_bf16 v7, v3, v3, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd6550008, 0x03fe1102, 0x00007fff    ; 015fc: v_add3_u32 v8, v2, v8, 0x7fff
    dd 0xbf870194    ; 01608: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6100002, 0x02052104    ; 0160c: v_bfe_u32 v2, v4, 16, 1
    dd 0x060a0f05    ; 01614: v_add_f32_e32 v5, v5, v7
    dd 0xbf870193    ; 01618: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc3d1807, 0x9a021108    ; 0161c: v_fma_mix_f32_bf16 v7, v8, v8, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xd6550009, 0x03fe0504, 0x00007fff    ; 01624: v_add3_u32 v9, v4, v2, 0x7fff
    dd 0x360402ff, 0xffff0000    ; 01630: v_and_b32_e32 v2, 0xffff0000, v1
    dd 0xbe8000ff, 0xffff0000    ; 01638: s_mov_b32 s0, 0xffff0000
    dd 0xbf870483    ; 01640: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf112105, 0x00070000, 0x04400807    ; 01644: v_dual_add_f32 v7, v5, v7 :: v_dual_bitop2_b32 v4, s0, v8 bitop3:0x40
    dd 0xbf870003    ; 01650: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc3d180a, 0x9a021309    ; 01654: v_fma_mix_f32_bf16 v10, v9, v9, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x360606ff, 0xffff0000    ; 0165c: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0xbe8000ff, 0xffff0000    ; 01664: s_mov_b32 s0, 0xffff0000
    dd 0xbf870482    ; 0166c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf112107, 0x000a0000, 0x05400901    ; 01670: v_dual_add_f32 v1, v7, v10 :: v_dual_bitop2_b32 v5, s0, v9 bitop3:0x40
    dd 0x300e0c82    ; 0167c: v_lshlrev_b32_e32 v7, 2, v6
    dd 0xd44a0000, 0x02020c80    ; 01680: v_cmp_eq_u32_e64 s0, 0, v6
    dd 0x8514851d    ; 01688: s_lshr_b32 s20, s29, 5
    dd 0xbe850080    ; 0168c: s_mov_b32 s5, 0
    dd 0x3a180ec0    ; 01690: v_xor_b32_e32 v12, 64, v7
    dd 0xdacc0000, 0x0800010c    ; 01694: ds_bpermute_b32 v8, v12, v1
    dd 0xbfc60000    ; 0169c: s_wait_dscnt 0x0
    dd 0xcf112101, 0x000800a0, 0x0d140701    ; 016a0: v_dual_add_f32 v1, v1, v8 :: v_dual_bitop2_b32 v13, 32, v7 bitop3:0x14
    dd 0x3a1c0e90    ; 016ac: v_xor_b32_e32 v14, 16, v7
    dd 0x3a1e0e88    ; 016b0: v_xor_b32_e32 v15, 8, v7
    dd 0x3a200e84    ; 016b4: v_xor_b32_e32 v16, 4, v7
    dd 0xdacc0000, 0x0800010d    ; 016b8: ds_bpermute_b32 v8, v13, v1
    dd 0xbfc60000    ; 016c0: s_wait_dscnt 0x0
    dd 0x06021101    ; 016c4: v_add_f32_e32 v1, v1, v8
    dd 0xdacc0000, 0x0800010e    ; 016c8: ds_bpermute_b32 v8, v14, v1
    dd 0xbfc60000    ; 016d0: s_wait_dscnt 0x0
    dd 0x06021101    ; 016d4: v_add_f32_e32 v1, v1, v8
    dd 0xdacc0000, 0x0800010f    ; 016d8: ds_bpermute_b32 v8, v15, v1
    dd 0xbfc60000    ; 016e0: s_wait_dscnt 0x0
    dd 0x06021101    ; 016e4: v_add_f32_e32 v1, v1, v8
    dd 0xdacc0000, 0x07000110    ; 016e8: ds_bpermute_b32 v7, v16, v1
    dd 0xbe812000    ; 016f0: s_and_saveexec_b32 s1, s0
    dd 0xbfa50007    ; 016f4: s_cbranch_execz 7
    dd 0x84028214    ; 016f8: s_lshl_b32 s2, s20, 2
    dd 0xbfc60000    ; 016fc: s_wait_dscnt 0x0
    dd 0xcf108101, 0x00070002, 0x07000001    ; 01700: v_dual_add_f32 v1, v1, v7 :: v_dual_mov_b32 v7, s2
    dd 0xd8340000, 0x00000107    ; 0170c: ds_store_b32 v7, v1
    dd 0x8c7e017e    ; 01714: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc90000    ; 01718: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 0171c: s_barrier_signal -1
    dd 0x7e260280    ; 01720: v_mov_b32_e32 v19, 0
    dd 0xbf94ffff    ; 01724: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x08000013    ; 01728: ds_load_b128 v[8:11], v19
    dd 0xbfc60000    ; 01730: s_wait_dscnt 0x0
    dd 0xca100109, 0x1414010a    ; 01734: v_dual_mov_b32 v20, v9 :: v_dual_mov_b32 v21, v10
    dd 0x7e12030b    ; 0173c: v_mov_b32_e32 v9, v11
    dd 0xbf870091    ; 01740: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc294008, 0x1a021114    ; 01744: v_pk_add_f32 v[8:9], v[20:21], v[8:9]
    dd 0x7e020509    ; 0174c: v_readfirstlane_b32 s1, v9
    dd 0xbf8705a2    ; 01750: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_3)
    dd 0x7e040508    ; 01754: v_readfirstlane_b32 s2, v8
    dd 0xa0010102    ; 01758: s_add_f32 s1, s2, s1
    dd 0xa201ff01, 0x3b000000    ; 0175c: s_mul_f32 s1, s1, 0x3b000000
    dd 0xbf87059b    ; 01764: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa001ff01, 0x1e3ce508    ; 01768: s_add_f32 s1, s1, 0x1e3ce508
    dd 0xa202ff01, 0x4f800000    ; 01770: s_mul_f32 s2, s1, 0x4f800000
    dd 0xbf41ff01, 0x0f800000    ; 01778: s_cmp_lt_f32 s1, 0xf800000
    dd 0xbf87049a    ; 01780: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x98020102    ; 01784: s_cselect_b32 s2, s2, s1
    dd 0xd6880003, 0x02010002    ; 01788: v_s_sqrt_f32 s3, s2
    dd 0xbe860002    ; 01790: s_mov_b32 s6, s2
    dd 0xbf870495    ; 01794: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8104c103    ; 01798: s_add_co_i32 s4, s3, -1
    dd 0x8d07ff04, 0x80000000    ; 0179c: s_xor_b32 s7, s4, 0x80000000
    dd 0xbf870529    ; 017a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_2)
    dd 0xa3860307    ; 017a8: s_fmac_f32 s6, s7, s3
    dd 0xbe870002    ; 017ac: s_mov_b32 s7, s2
    dd 0xbf438006    ; 017b0: s_cmp_le_f32 s6, 0
    dd 0x98040304    ; 017b4: s_cselect_b32 s4, s4, s3
    dd 0x81068103    ; 017b8: s_add_co_i32 s6, s3, 1
    dd 0xbf870499    ; 017bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d08ff06, 0x80000000    ; 017c0: s_xor_b32 s8, s6, 0x80000000
    dd 0xa3870308    ; 017c8: s_fmac_f32 s7, s8, s3
    dd 0xd47e0003, 0x0201fe02, 0x00000260    ; 017cc: v_cmp_class_f32_e64 s3, s2, 0x260
    dd 0xbf8705ca    ; 017d8: s_delay_alu instid0(SALU_CYCLE_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xbf448007    ; 017dc: s_cmp_gt_f32 s7, 0
    dd 0x98040406    ; 017e0: s_cselect_b32 s4, s6, s4
    dd 0xbf41ff01, 0x0f800000    ; 017e4: s_cmp_lt_f32 s1, 0xf800000
    dd 0xa201ff04, 0x37800000    ; 017ec: s_mul_f32 s1, s4, 0x37800000
    dd 0x98010401    ; 017f4: s_cselect_b32 s1, s1, s4
    dd 0x8b037e03    ; 017f8: s_and_b32 s3, s3, exec_lo
    dd 0x98010102    ; 017fc: s_cselect_b32 s1, s2, s1
    dd 0x8b0aff1d, 0xffffffe0    ; 01800: s_and_b32 s10, s29, 0xffffffe0
    dd 0xd6fc7c07, 0x03c80201    ; 01808: v_div_scale_f32 v7, null, s1, s1, 1.0
    dd 0x38240c0a    ; 01810: v_or_b32_e32 v18, s10, v6
    dd 0x84828a26    ; 01814: s_lshl_b64 s[2:3], s[38:39], 10
    dd 0xbfc70000    ; 01818: s_wait_kmcnt 0x0
    dd 0xbe84000c    ; 0181c: s_mov_b32 s4, s12
    dd 0xa9860218    ; 01820: s_add_nc_u64 s[6:7], s[24:25], s[2:3]
    dd 0x84848804    ; 01824: s_lshl_b64 s[4:5], s[4:5], 8
    dd 0x3e102481    ; 01828: v_lshlrev_b64_e32 v[8:9], 1, v[18:19]
    dd 0xbf0aff1d, 0x000001c0    ; 0182c: s_cmp_lt_u32 s29, 0x1c0
    dd 0xa9880412    ; 01834: s_add_nc_u64 s[8:9], s[18:19], s[4:5]
    dd 0xbf870001    ; 01838: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50141010    ; 0183c: v_add_nc_u64_e32 v[10:11], s[16:17], v[8:9]
    dd 0x50101006    ; 01840: v_add_nc_u64_e32 v[8:9], s[6:7], v[8:9]
    dd 0xee04807c, 0x00000001, 0x0000000a    ; 01844: global_load_u16 v1, v[10:11], off
    dd 0xbfc50000    ; 01850: s_wait_xcnt 0x0
    dd 0x7e145507    ; 01854: v_rcp_f32_e32 v10, v7
    dd 0x7e000000    ; 01858: v_nop
    dd 0x3a0e0eff, 0x80000000    ; 0185c: v_xor_b32_e32 v7, 0x80000000, v7
    dd 0xbf870085    ; 01864: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x03ca1507    ; 01868: v_fma_f32 v11, v7, v10, 1.0
    dd 0xbf8700a1    ; 01870: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x5614150b    ; 01874: v_fmac_f32_e32 v10, v11, v10
    dd 0xd6fc6a0b, 0x03c802f2    ; 01878: v_div_scale_f32 v11, vcc_lo, 1.0, s1, 1.0
    dd 0x1022150b    ; 01880: v_mul_f32_e32 v17, v11, v10
    dd 0xbf870091    ; 01884: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130012, 0x042e2307    ; 01888: v_fma_f32 v18, v7, v17, v11
    dd 0x56221512    ; 01890: v_fmac_f32_e32 v17, v18, v10
    dd 0xbf870091    ; 01894: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56162307    ; 01898: v_fmac_f32_e32 v11, v7, v17
    dd 0xd6370007, 0x0446150b    ; 0189c: v_div_fmas_f32 v7, v11, v10, v17
    dd 0xbf870091    ; 018a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270011, 0x03c80307    ; 018a8: v_div_fixup_f32 v17, v7, s1, 1.0
    dd 0xcf0d2111, 0x00020081, 0x07400002    ; 018b0: v_dual_mul_f32 v2, v17, v2 :: v_dual_bitop2_b32 v7, 1, v0 bitop3:0x40
    dd 0xbf8701b1    ; 018bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x02020e80    ; 018c0: v_cmp_eq_u32_e64 s1, 0, v7
    dd 0xd44a0003, 0x02020e81    ; 018c8: v_cmp_eq_u32_e64 s3, 1, v7
    dd 0xbfc00000    ; 018d0: s_wait_loadcnt 0x0
    dd 0xcc3d0001, 0x8a020501    ; 018d4: v_fma_mix_f32_bf16 v1, v1, v2, neg(0) op_sel_hi:[1,0,0]
    dd 0xbf870091    ; 018dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100002, 0x02052101    ; 018e0: v_bfe_u32 v2, v1, 16, 1
    dd 0xd6550001, 0x03fe0501, 0x00007fff    ; 018e8: v_add3_u32 v1, v1, v2, 0x7fff
    dd 0xd6570002, 0x03fd3d00, 0xfffffe40    ; 018f4: v_and_or_b32 v2, v0, 30, 0xfffffe40
    dd 0xbf870002    ; 01900: s_delay_alu instid0(VALU_DEP_2)
    dd 0x362402ff, 0xffff0000    ; 01904: v_and_b32_e32 v18, 0xffff0000, v1
    dd 0xee09407c, 0x00800000, 0x00000008    ; 0190c: global_store_d16_hi_b16 v[8:9], v1, off
    dd 0xbfa2001f    ; 01918: s_cbranch_scc1 31
    dd 0x4a10040a    ; 0191c: v_add_nc_u32_e32 v8, s10, v2
    dd 0xdacc0000, 0x01001210    ; 01920: ds_bpermute_b32 v1, v16, v18
    dd 0x3412109f    ; 01928: v_ashrrev_i32_e32 v9, 31, v8
    dd 0xbf870001    ; 0192c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x00210508    ; 01930: v_lshl_add_u64 v[8:9], v[8:9], 2, s[8:9]
    dd 0xee05407c, 0x0000000a, 0x00000008    ; 01938: global_load_b64 v[10:11], v[8:9], off
    dd 0xbfc80000    ; 01944: s_wait_loadcnt_dscnt 0x0
    dd 0xbfc50000    ; 01948: s_wait_xcnt 0x0
    dd 0xc8c6030b, 0x0806250a    ; 0194c: v_dual_mul_f32 v8, v11, v1 :: v_dual_mul_f32 v7, v10, v18
    dd 0xbe822003    ; 01954: s_and_saveexec_b32 s2, s3
    dd 0xbf870009    ; 01958: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02027e    ; 0195c: s_xor_b32 s2, exec_lo, s2
    dd 0xbf870001    ; 01960: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06021107    ; 01964: v_add_f32_e32 v1, v7, v8
    dd 0xbe823002    ; 01968: s_and_not1_saveexec_b32 s2, s2
    dd 0x08021107    ; 0196c: v_sub_f32_e32 v1, v7, v8
    dd 0x8c7e027e    ; 01970: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870091    ; 01974: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100007, 0x02052101    ; 01978: v_bfe_u32 v7, v1, 16, 1
    dd 0xd6550001, 0x03fe0f01, 0x00007fff    ; 01980: v_add3_u32 v1, v1, v7, 0x7fff
    dd 0xbf870001    ; 0198c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362402ff, 0xffff0000    ; 01990: v_and_b32_e32 v18, 0xffff0000, v1
    dd 0x8b028425    ; 01998: s_and_b32 s2, s37, 4
    dd 0xbf0d8225    ; 0199c: s_bitcmp1_b32 s37, 2
    dd 0xca2a0080, 0x07080c81    ; 019a0: v_dual_mov_b32 v7, 0 :: v_dual_lshrrev_b32 v8, 1, v6
    dd 0x981280c1    ; 019a8: s_cselect_b32 s18, -1, 0
    dd 0xbf068002    ; 019ac: s_cmp_eq_u32 s2, 0
    dd 0xbe8f0080    ; 019b0: s_mov_b32 s15, 0
    dd 0x980280c1    ; 019b4: s_cselect_b32 s2, -1, 0
    dd 0xbe8e000d    ; 019b8: s_mov_b32 s14, s13
    dd 0x8b6a7e02    ; 019bc: s_and_b32 vcc_lo, s2, exec_lo
    dd 0x98028889    ; 019c0: s_cselect_b32 s2, 9, 8
    dd 0x980b8584    ; 019c4: s_cselect_b32 s11, 4, 5
    dd 0xcf212107, 0x0000008f, 0x0a400009    ; 019c8: v_dual_mov_b32 v9, v7 :: v_dual_bitop2_b32 v10, 15, v0 bitop3:0x40
    dd 0xca2a0107, 0x01000c84    ; 019d4: v_dual_mov_b32 v1, v7 :: v_dual_lshrrev_b32 v0, 4, v6
    dd 0x8484020e    ; 019dc: s_lshl_b64 s[4:5], s[14:15], s2
    dd 0x84960b0e    ; 019e0: s_lshl_b64 s[22:23], s[14:15], s11
    dd 0xa98c041a    ; 019e4: s_add_nc_u64 s[12:13], s[26:27], s[4:5]
    dd 0xa9841622    ; 019e8: s_add_nc_u64 s[4:5], s[34:35], s[22:23]
    dd 0x5010100c    ; 019ec: v_add_nc_u64_e32 v[8:9], s[12:13], v[8:9]
    dd 0x50000004    ; 019f0: v_add_nc_u64_e32 v[0:1], s[4:5], v[0:1]
    dd 0xd44a0002, 0x02021480    ; 019f4: v_cmp_eq_u32_e64 s2, 0, v10
    dd 0x362624ff, 0x7fffffff    ; 019fc: v_and_b32_e32 v19, 0x7fffffff, v18
    dd 0xbe8b00c1    ; 01a04: s_mov_b32 s11, -1
    dd 0xbfa40081    ; 01a08: s_cbranch_vccnz 129
    dd 0xdacc0000, 0x0a00130d    ; 01a0c: ds_bpermute_b32 v10, v13, v19
    dd 0xbfc60000    ; 01a14: s_wait_dscnt 0x0
    dd 0xd516010a, 0x02021512    ; 01a18: v_max_num_f32_e64 v10, |v18|, v10
    dd 0xdacc0000, 0x0b000a0e    ; 01a20: ds_bpermute_b32 v11, v14, v10
    dd 0xbfc60000    ; 01a28: s_wait_dscnt 0x0
    dd 0x2c14170a    ; 01a2c: v_max_num_f32_e32 v10, v10, v11
    dd 0xdacc0000, 0x0b000a0f    ; 01a30: ds_bpermute_b32 v11, v15, v10
    dd 0xbfc60000    ; 01a38: s_wait_dscnt 0x0
    dd 0x2c14170a    ; 01a3c: v_max_num_f32_e32 v10, v10, v11
    dd 0xdacc0000, 0x0b000a10    ; 01a40: ds_bpermute_b32 v11, v16, v10
    dd 0xbfc60000    ; 01a48: s_wait_dscnt 0x0
    dd 0xd62a000a, 0x03fe170a, 0x3c400000    ; 01a4c: v_max3_num_f32 v10, v10, v11, 0x3c400000
    dd 0xbf870121    ; 01a58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c0b, 0x0429feff, 0x40c00000    ; 01a5c: v_div_scale_f32 v11, null, 0x40c00000, 0x40c00000, v10
    dd 0xd6fc6a16, 0x0429ff0a, 0x40c00000    ; 01a68: v_div_scale_f32 v22, vcc_lo, v10, 0x40c00000, v10
    dd 0x7e28550b    ; 01a74: v_rcp_f32_e32 v20, v11
    dd 0x7e000000    ; 01a78: v_nop
    dd 0xbf870095    ; 01a7c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130015, 0x23ca290b    ; 01a80: v_fma_f32 v21, -v11, v20, 1.0
    dd 0x56282915    ; 01a88: v_fmac_f32_e32 v20, v21, v20
    dd 0xbf870091    ; 01a8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102a2916    ; 01a90: v_mul_f32_e32 v21, v22, v20
    dd 0xd6130017, 0x245a2b0b    ; 01a94: v_fma_f32 v23, -v11, v21, v22
    dd 0xbf870091    ; 01a9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2917    ; 01aa0: v_fmac_f32_e32 v21, v23, v20
    dd 0xd613000b, 0x245a2b0b    ; 01aa4: v_fma_f32 v11, -v11, v21, v22
    dd 0xbf870091    ; 01aac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd637000b, 0x0456290b    ; 01ab0: v_div_fmas_f32 v11, v11, v20, v21
    dd 0xd627000b, 0x0429ff0b, 0x40c00000    ; 01ab8: v_div_fixup_f32 v11, v11, 0x40c00000, v10
    dd 0x7e143880    ; 01ac4: v_mov_b16_e32 v10.l, 0
    dd 0x7f143987    ; 01ac8: v_mov_b16_e32 v10.h, v7.h
    dd 0xbf870093    ; 01acc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2a1616ff, 0x43e00000    ; 01ad0: v_min_num_f32_e32 v11, 0x43e00000, v11
    dd 0xd769000a, 0x0201010b    ; 01ad8: v_cvt_pk_fp8_f32 v10.l, v11, 0
    dd 0xbf870091    ; 01ae0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e16d90a    ; 01ae4: v_cvt_f32_fp8_e32 v11, v10
    dd 0x102816ff, 0x3e800000    ; 01ae8: v_mul_f32_e32 v20, 0x3e800000, v11
    dd 0x102a16ff, 0x3f400000    ; 01af0: v_mul_f32_e32 v21, 0x3f400000, v11
    dd 0x102c16ff, 0x3fa00000    ; 01af8: v_mul_f32_e32 v22, 0x3fa00000, v11
    dd 0x102e16ff, 0x3fe00000    ; 01b00: v_mul_f32_e32 v23, 0x3fe00000, v11
    dd 0x103016ff, 0x40200000    ; 01b08: v_mul_f32_e32 v24, 0x40200000, v11
    dd 0xd414010b, 0x02022912    ; 01b10: v_cmp_gt_f32_e64 s11, |v18|, v20
    dd 0x103216ff, 0x40600000    ; 01b18: v_mul_f32_e32 v25, 0x40600000, v11
    dd 0xd414016a, 0x02022d12    ; 01b20: v_cmp_gt_f32_e64 vcc_lo, |v18|, v22
    dd 0x101616ff, 0x40a00000    ; 01b28: v_mul_f32_e32 v11, 0x40a00000, v11
    dd 0xbf8700a4    ; 01b30: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x002d0280    ; 01b34: v_cndmask_b32_e64 v20, 0, 1, s11
    dd 0xd416010b, 0x02022b12    ; 01b3c: v_cmp_ge_f32_e64 s11, |v18|, v21
    dd 0xd5010015, 0x002d0280    ; 01b44: v_cndmask_b32_e64 v21, 0, 1, s11
    dd 0xd416010b, 0x02022f12    ; 01b4c: v_cmp_ge_f32_e64 s11, |v18|, v23
    dd 0xbf870112    ; 01b54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c14, 0x01aa2b14    ; 01b58: v_add_co_ci_u32_e64 v20, null, v20, v21, vcc_lo
    dd 0xd5010017, 0x002d0280    ; 01b60: v_cndmask_b32_e64 v23, 0, 1, s11
    dd 0xd416010b, 0x02023312    ; 01b68: v_cmp_ge_f32_e64 s11, |v18|, v25
    dd 0xd414016a, 0x02023112    ; 01b70: v_cmp_gt_f32_e64 vcc_lo, |v18|, v24
    dd 0xbf870112    ; 01b78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010015, 0x002d0280    ; 01b7c: v_cndmask_b32_e64 v21, 0, 1, s11
    dd 0xd5207c14, 0x01aa2f14    ; 01b84: v_add_co_ci_u32_e64 v20, null, v20, v23, vcc_lo
    dd 0xd414016a, 0x02021712    ; 01b8c: v_cmp_gt_f32_e64 vcc_lo, |v18|, v11
    dd 0xbf8700a1    ; 01b94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5207c0b, 0x01aa2b14    ; 01b98: v_add_co_ci_u32_e64 v11, null, v20, v21, vcc_lo
    dd 0x3228249c    ; 01ba0: v_lshrrev_b32_e32 v20, 28, v18
    dd 0xd657000b, 0x042d1114    ; 01ba4: v_and_or_b32 v11, v20, 8, v11
    dd 0xdacc0000, 0x14000b10    ; 01bac: ds_bpermute_b32 v20, v16, v11
    dd 0xbe8b2001    ; 01bb4: s_and_saveexec_b32 s11, s1
    dd 0xbfa50008    ; 01bb8: s_cbranch_execz 8
    dd 0x840e8414    ; 01bbc: s_lshl_b32 s14, s20, 4
    dd 0xbfc60000    ; 01bc0: s_wait_dscnt 0x0
    dd 0xd656000b, 0x042d0914    ; 01bc4: v_lshl_or_b32 v11, v20, 4, v11
    dd 0x502c100e    ; 01bcc: v_add_nc_u64_e32 v[22:23], s[14:15], v[8:9]
    dd 0xee06007c, 0x05800000, 0x00000016    ; 01bd0: global_store_b8 v[22:23], v11, off
    dd 0xbfc50000    ; 01bdc: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01be0: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2002    ; 01be4: s_and_saveexec_b32 s11, s2
    dd 0xbfa50006    ; 01be8: s_cbranch_execz 6
    dd 0x840e8114    ; 01bec: s_lshl_b32 s14, s20, 1
    dd 0xbfc60000    ; 01bf0: s_wait_dscnt 0x0
    dd 0x5028000e    ; 01bf4: v_add_nc_u64_e32 v[20:21], s[14:15], v[0:1]
    dd 0xee06007c, 0x05000000, 0x00000014    ; 01bf8: global_store_b8 v[20:21], v10, off
    dd 0xbfc50000    ; 01c04: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01c08: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b0080    ; 01c0c: s_mov_b32 s11, 0
    dd 0x50140c0c    ; 01c10: v_add_nc_u64_e32 v[10:11], s[12:13], v[6:7]
    dd 0x8b6a0b7e    ; 01c14: s_and_b32 vcc_lo, exec_lo, s11
    dd 0xbfa3005e    ; 01c18: s_cbranch_vccz 94
    dd 0xdacc0000, 0x0700130c    ; 01c1c: ds_bpermute_b32 v7, v12, v19
    dd 0xbe8b00ff, 0xc3e00000    ; 01c24: s_mov_b32 s11, 0xc3e00000
    dd 0xbfc60000    ; 01c2c: s_wait_dscnt 0x0
    dd 0xd5160107, 0x02020f12    ; 01c30: v_max_num_f32_e64 v7, |v18|, v7
    dd 0xdacc0000, 0x1300070d    ; 01c38: ds_bpermute_b32 v19, v13, v7
    dd 0xbfc60000    ; 01c40: s_wait_dscnt 0x0
    dd 0x2c0e2707    ; 01c44: v_max_num_f32_e32 v7, v7, v19
    dd 0xdacc0000, 0x1300070e    ; 01c48: ds_bpermute_b32 v19, v14, v7
    dd 0xbfc60000    ; 01c50: s_wait_dscnt 0x0
    dd 0x2c0e2707    ; 01c54: v_max_num_f32_e32 v7, v7, v19
    dd 0xdacc0000, 0x1300070f    ; 01c58: ds_bpermute_b32 v19, v15, v7
    dd 0xbfc60000    ; 01c60: s_wait_dscnt 0x0
    dd 0x2c0e2707    ; 01c64: v_max_num_f32_e32 v7, v7, v19
    dd 0xdacc0000, 0x13000710    ; 01c68: ds_bpermute_b32 v19, v16, v7
    dd 0xbfc60000    ; 01c70: s_wait_dscnt 0x0
    dd 0xd62a0007, 0x03fe2707, 0x38d1b717    ; 01c74: v_max3_num_f32 v7, v7, v19, 0x38d1b717
    dd 0xbf870121    ; 01c80: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c13, 0x041dfeff, 0x43e00000    ; 01c84: v_div_scale_f32 v19, null, 0x43e00000, 0x43e00000, v7
    dd 0xd6fc6a16, 0x041dff07, 0x43e00000    ; 01c90: v_div_scale_f32 v22, vcc_lo, v7, 0x43e00000, v7
    dd 0x7e285513    ; 01c9c: v_rcp_f32_e32 v20, v19
    dd 0x7e000000    ; 01ca0: v_nop
    dd 0xbf870095    ; 01ca4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130015, 0x23ca2913    ; 01ca8: v_fma_f32 v21, -v19, v20, 1.0
    dd 0x56282915    ; 01cb0: v_fmac_f32_e32 v20, v21, v20
    dd 0xbf870091    ; 01cb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102a2916    ; 01cb8: v_mul_f32_e32 v21, v22, v20
    dd 0xd6130017, 0x245a2b13    ; 01cbc: v_fma_f32 v23, -v19, v21, v22
    dd 0xbf870091    ; 01cc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2917    ; 01cc8: v_fmac_f32_e32 v21, v23, v20
    dd 0xd6130013, 0x245a2b13    ; 01ccc: v_fma_f32 v19, -v19, v21, v22
    dd 0xbf8701b1    ; 01cd4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6370013, 0x04562913    ; 01cd8: v_div_fmas_f32 v19, v19, v20, v21
    dd 0x7e280280    ; 01ce0: v_mov_b32_e32 v20, 0
    dd 0x7e283880    ; 01ce4: v_mov_b16_e32 v20.l, 0
    dd 0xd6270007, 0x041dff13, 0x43e00000    ; 01ce8: v_div_fixup_f32 v7, v19, 0x43e00000, v7
    dd 0xbf870091    ; 01cf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0eff, 0x007fffff    ; 01cf8: v_add_nc_u32_e32 v7, 0x7fffff, v7
    dd 0x320e0e97    ; 01d00: v_lshrrev_b32_e32 v7, 23, v7
    dd 0xbf870121    ; 01d04: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26260eff, 0x000000fe    ; 01d08: v_min_u32_e32 v19, 0xfe, v7
    dd 0x7c9a0e80    ; 01d10: v_cmp_ne_u32_e32 vcc_lo, 0, v7
    dd 0x020e2681    ; 01d14: v_cndmask_b32_e32 v7, 1, v19, vcc_lo
    dd 0xbf870121    ; 01d18: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30260e97    ; 01d1c: v_lshlrev_b32_e32 v19, 23, v7
    dd 0x7c9a0eff, 0x000000fe    ; 01d20: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v7
    dd 0x4c2626ff, 0x7f000000    ; 01d28: v_sub_nc_u32_e32 v19, 0x7f000000, v19
    dd 0xbf870091    ; 01d30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022626ff, 0x00400000    ; 01d34: v_cndmask_b32_e32 v19, 0x400000, v19, vcc_lo
    dd 0x10242712    ; 01d3c: v_mul_f32_e32 v18, v18, v19
    dd 0xbf8704a1    ; 01d40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6690015, 0x03fc1712, 0x43e00000    ; 01d44: v_maxmin_num_f32 v21, v18, s11, 0x43e00000
    dd 0x860b9f0a    ; 01d50: s_ashr_i32 s11, s10, 31
    dd 0x5024140a    ; 01d54: v_add_nc_u64_e32 v[18:19], s[10:11], v[10:11]
    dd 0xbf870002    ; 01d58: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7690014, 0x02010115    ; 01d5c: v_cvt_pk_fp8_f32 v20.l, v21, 0
    dd 0xee06007c, 0x0a000000, 0x00000012    ; 01d64: global_store_b8 v[18:19], v20, off
    dd 0xbfc50000    ; 01d70: s_wait_xcnt 0x0
    dd 0xbe8a2000    ; 01d74: s_and_saveexec_b32 s10, s0
    dd 0xbfa50004    ; 01d78: s_cbranch_execz 4
    dd 0x7e240214    ; 01d7c: v_mov_b32_e32 v18, s20
    dd 0xee060004, 0x03800000, 0x00000012    ; 01d80: global_store_b8 v18, v7, s[4:5]
    dd 0xbfc50000    ; 01d8c: s_wait_xcnt 0x0
    dd 0x8c7e0a7e    ; 01d90: s_or_b32 exec_lo, exec_lo, s10
    dd 0x810b8414    ; 01d94: s_add_co_i32 s11, s20, 4
    dd 0x10060711    ; 01d98: v_mul_f32_e32 v3, v17, v3
    dd 0x840a850b    ; 01d9c: s_lshl_b32 s10, s11, 5
    dd 0xbf0aff1d, 0x00000140    ; 01da0: s_cmp_lt_u32 s29, 0x140
    dd 0xcf212080, 0x0000000a, 0x12540613    ; 01da8: v_dual_mov_b32 v19, 0 :: v_dual_bitop2_b32 v18, s10, v6 bitop3:0x54
    dd 0xbf8700a1    ; 01db4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3e242481    ; 01db8: v_lshlrev_b64_e32 v[18:19], 1, v[18:19]
    dd 0xbfc60000    ; 01dbc: s_wait_dscnt 0x0
    dd 0x50282410    ; 01dc0: v_add_nc_u64_e32 v[20:21], s[16:17], v[18:19]
    dd 0x50242406    ; 01dc4: v_add_nc_u64_e32 v[18:19], s[6:7], v[18:19]
    dd 0xee04807c, 0x00000007, 0x00000014    ; 01dc8: global_load_u16 v7, v[20:21], off
    dd 0xbfc00000    ; 01dd4: s_wait_loadcnt 0x0
    dd 0xcc3d0003, 0x8a020707    ; 01dd8: v_fma_mix_f32_bf16 v3, v7, v3, neg(0) op_sel_hi:[1,0,0]
    dd 0xbf870091    ; 01de0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100007, 0x02052103    ; 01de4: v_bfe_u32 v7, v3, 16, 1
    dd 0xd6550007, 0x03fe0f03, 0x00007fff    ; 01dec: v_add3_u32 v7, v3, v7, 0x7fff
    dd 0xbf870001    ; 01df8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36060eff, 0xffff0000    ; 01dfc: v_and_b32_e32 v3, 0xffff0000, v7
    dd 0xee09407c, 0x03800000, 0x00000012    ; 01e04: global_store_d16_hi_b16 v[18:19], v7, off
    dd 0xbfa2001f    ; 01e10: s_cbranch_scc1 31
    dd 0x4a24040a    ; 01e14: v_add_nc_u32_e32 v18, s10, v2
    dd 0xdacc0000, 0x07000310    ; 01e18: ds_bpermute_b32 v7, v16, v3
    dd 0x3426249f    ; 01e20: v_ashrrev_i32_e32 v19, 31, v18
    dd 0xbf870001    ; 01e24: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520012, 0x00210512    ; 01e28: v_lshl_add_u64 v[18:19], v[18:19], 2, s[8:9]
    dd 0xee05407c, 0x00000014, 0x00000012    ; 01e30: global_load_b64 v[20:21], v[18:19], off
    dd 0xbfc80000    ; 01e3c: s_wait_loadcnt_dscnt 0x0
    dd 0xbfc50000    ; 01e40: s_wait_xcnt 0x0
    dd 0x10240f15    ; 01e44: v_mul_f32_e32 v18, v21, v7
    dd 0x100e0714    ; 01e48: v_mul_f32_e32 v7, v20, v3
    dd 0xbe8c2003    ; 01e4c: s_and_saveexec_b32 s12, s3
    dd 0xbf870009    ; 01e50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0c0c7e    ; 01e54: s_xor_b32 s12, exec_lo, s12
    dd 0xbf870001    ; 01e58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06062507    ; 01e5c: v_add_f32_e32 v3, v7, v18
    dd 0xbe8c300c    ; 01e60: s_and_not1_saveexec_b32 s12, s12
    dd 0x08062507    ; 01e64: v_sub_f32_e32 v3, v7, v18
    dd 0x8c7e0c7e    ; 01e68: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbf870091    ; 01e6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100007, 0x02052103    ; 01e70: v_bfe_u32 v7, v3, 16, 1
    dd 0xd6550003, 0x03fe0f03, 0x00007fff    ; 01e78: v_add3_u32 v3, v3, v7, 0x7fff
    dd 0xbf870001    ; 01e84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x360606ff, 0xffff0000    ; 01e88: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x8b0c7e12    ; 01e90: s_and_b32 s12, s18, exec_lo
    dd 0xbf8704a1    ; 01e94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x360e06ff, 0x7fffffff    ; 01e98: v_and_b32_e32 v7, 0x7fffffff, v3
    dd 0x980c8081    ; 01ea0: s_cselect_b32 s12, 1, 0
    dd 0xbf07810c    ; 01ea4: s_cmp_lg_u32 s12, 1
    dd 0xbe8c00c1    ; 01ea8: s_mov_b32 s12, -1
    dd 0xbfa20084    ; 01eac: s_cbranch_scc1 132
    dd 0xdacc0000, 0x1200070d    ; 01eb0: ds_bpermute_b32 v18, v13, v7
    dd 0xbfc60000    ; 01eb8: s_wait_dscnt 0x0
    dd 0xd5160112, 0x02022503    ; 01ebc: v_max_num_f32_e64 v18, |v3|, v18
    dd 0xdacc0000, 0x1300120e    ; 01ec4: ds_bpermute_b32 v19, v14, v18
    dd 0xbfc60000    ; 01ecc: s_wait_dscnt 0x0
    dd 0x2c242712    ; 01ed0: v_max_num_f32_e32 v18, v18, v19
    dd 0xdacc0000, 0x1300120f    ; 01ed4: ds_bpermute_b32 v19, v15, v18
    dd 0xbfc60000    ; 01edc: s_wait_dscnt 0x0
    dd 0x2c242712    ; 01ee0: v_max_num_f32_e32 v18, v18, v19
    dd 0xdacc0000, 0x13001210    ; 01ee4: ds_bpermute_b32 v19, v16, v18
    dd 0xbfc60000    ; 01eec: s_wait_dscnt 0x0
    dd 0xd62a0012, 0x03fe2712, 0x3c400000    ; 01ef0: v_max3_num_f32 v18, v18, v19, 0x3c400000
    dd 0xbf870121    ; 01efc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c13, 0x0449feff, 0x40c00000    ; 01f00: v_div_scale_f32 v19, null, 0x40c00000, 0x40c00000, v18
    dd 0xd6fc6a16, 0x0449ff12, 0x40c00000    ; 01f0c: v_div_scale_f32 v22, vcc_lo, v18, 0x40c00000, v18
    dd 0x7e285513    ; 01f18: v_rcp_f32_e32 v20, v19
    dd 0x7e000000    ; 01f1c: v_nop
    dd 0xbf870095    ; 01f20: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130015, 0x23ca2913    ; 01f24: v_fma_f32 v21, -v19, v20, 1.0
    dd 0x56282915    ; 01f2c: v_fmac_f32_e32 v20, v21, v20
    dd 0xbf870091    ; 01f30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102a2916    ; 01f34: v_mul_f32_e32 v21, v22, v20
    dd 0xd6130017, 0x245a2b13    ; 01f38: v_fma_f32 v23, -v19, v21, v22
    dd 0xbf870091    ; 01f40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2917    ; 01f44: v_fmac_f32_e32 v21, v23, v20
    dd 0xd6130013, 0x245a2b13    ; 01f48: v_fma_f32 v19, -v19, v21, v22
    dd 0xbf870091    ; 01f50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370013, 0x04562913    ; 01f54: v_div_fmas_f32 v19, v19, v20, v21
    dd 0xd6270013, 0x0449ff13, 0x40c00000    ; 01f5c: v_div_fixup_f32 v19, v19, 0x40c00000, v18
    dd 0x7e240280    ; 01f68: v_mov_b32_e32 v18, 0
    dd 0x7e243880    ; 01f6c: v_mov_b16_e32 v18.l, 0
    dd 0xbf870093    ; 01f70: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2a2626ff, 0x43e00000    ; 01f74: v_min_num_f32_e32 v19, 0x43e00000, v19
    dd 0xd7690012, 0x02010113    ; 01f7c: v_cvt_pk_fp8_f32 v18.l, v19, 0
    dd 0xbf870091    ; 01f84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e26d912    ; 01f88: v_cvt_f32_fp8_e32 v19, v18
    dd 0x102826ff, 0x3e800000    ; 01f8c: v_mul_f32_e32 v20, 0x3e800000, v19
    dd 0x102a26ff, 0x3f400000    ; 01f94: v_mul_f32_e32 v21, 0x3f400000, v19
    dd 0x102c26ff, 0x3fa00000    ; 01f9c: v_mul_f32_e32 v22, 0x3fa00000, v19
    dd 0x102e26ff, 0x3fe00000    ; 01fa4: v_mul_f32_e32 v23, 0x3fe00000, v19
    dd 0x103026ff, 0x40200000    ; 01fac: v_mul_f32_e32 v24, 0x40200000, v19
    dd 0xd414010c, 0x02022903    ; 01fb4: v_cmp_gt_f32_e64 s12, |v3|, v20
    dd 0x103226ff, 0x40600000    ; 01fbc: v_mul_f32_e32 v25, 0x40600000, v19
    dd 0xd414016a, 0x02022d03    ; 01fc4: v_cmp_gt_f32_e64 vcc_lo, |v3|, v22
    dd 0x102626ff, 0x40a00000    ; 01fcc: v_mul_f32_e32 v19, 0x40a00000, v19
    dd 0xbf8700a4    ; 01fd4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00310280    ; 01fd8: v_cndmask_b32_e64 v20, 0, 1, s12
    dd 0xd416010c, 0x02022b03    ; 01fe0: v_cmp_ge_f32_e64 s12, |v3|, v21
    dd 0xd5010015, 0x00310280    ; 01fe8: v_cndmask_b32_e64 v21, 0, 1, s12
    dd 0xd416010c, 0x02022f03    ; 01ff0: v_cmp_ge_f32_e64 s12, |v3|, v23
    dd 0xbf870112    ; 01ff8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c14, 0x01aa2b14    ; 01ffc: v_add_co_ci_u32_e64 v20, null, v20, v21, vcc_lo
    dd 0xd5010017, 0x00310280    ; 02004: v_cndmask_b32_e64 v23, 0, 1, s12
    dd 0xd416010c, 0x02023303    ; 0200c: v_cmp_ge_f32_e64 s12, |v3|, v25
    dd 0xd414016a, 0x02023103    ; 02014: v_cmp_gt_f32_e64 vcc_lo, |v3|, v24
    dd 0xbf870112    ; 0201c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010015, 0x00310280    ; 02020: v_cndmask_b32_e64 v21, 0, 1, s12
    dd 0xd5207c14, 0x01aa2f14    ; 02028: v_add_co_ci_u32_e64 v20, null, v20, v23, vcc_lo
    dd 0xd414016a, 0x02022703    ; 02030: v_cmp_gt_f32_e64 vcc_lo, |v3|, v19
    dd 0xbf8700a1    ; 02038: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5207c13, 0x01aa2b14    ; 0203c: v_add_co_ci_u32_e64 v19, null, v20, v21, vcc_lo
    dd 0x3228069c    ; 02044: v_lshrrev_b32_e32 v20, 28, v3
    dd 0xd6570013, 0x044d1114    ; 02048: v_and_or_b32 v19, v20, 8, v19
    dd 0xdacc0000, 0x14001310    ; 02050: ds_bpermute_b32 v20, v16, v19
    dd 0xbe8c2001    ; 02058: s_and_saveexec_b32 s12, s1
    dd 0xbfa5000a    ; 0205c: s_cbranch_execz 10
    dd 0x840e840b    ; 02060: s_lshl_b32 s14, s11, 4
    dd 0xbfc60000    ; 02064: s_wait_dscnt 0x0
    dd 0xd6560013, 0x044d0914    ; 02068: v_lshl_or_b32 v19, v20, 4, v19
    dd 0x860f9f0e    ; 02070: s_ashr_i32 s15, s14, 31
    dd 0xbf870009    ; 02074: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x502c100e    ; 02078: v_add_nc_u64_e32 v[22:23], s[14:15], v[8:9]
    dd 0xee06007c, 0x09800000, 0x00000016    ; 0207c: global_store_b8 v[22:23], v19, off
    dd 0xbfc50000    ; 02088: s_wait_xcnt 0x0
    dd 0x8c7e0c7e    ; 0208c: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe8c2002    ; 02090: s_and_saveexec_b32 s12, s2
    dd 0xbfa50007    ; 02094: s_cbranch_execz 7
    dd 0x840e810b    ; 02098: s_lshl_b32 s14, s11, 1
    dd 0xbe8f0080    ; 0209c: s_mov_b32 s15, 0
    dd 0xbfc60000    ; 020a0: s_wait_dscnt 0x0
    dd 0x5028000e    ; 020a4: v_add_nc_u64_e32 v[20:21], s[14:15], v[0:1]
    dd 0xee06007c, 0x09000000, 0x00000014    ; 020a8: global_store_b8 v[20:21], v18, off
    dd 0xbfc50000    ; 020b4: s_wait_xcnt 0x0
    dd 0x8c7e0c7e    ; 020b8: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe8c0080    ; 020bc: s_mov_b32 s12, 0
    dd 0xbf870009    ; 020c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a0c7e    ; 020c4: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbfa3005e    ; 020c8: s_cbranch_vccz 94
    dd 0xdacc0000, 0x0700070c    ; 020cc: ds_bpermute_b32 v7, v12, v7
    dd 0xbe8b00ff, 0xc3e00000    ; 020d4: s_mov_b32 s11, 0xc3e00000
    dd 0xbfc60000    ; 020dc: s_wait_dscnt 0x0
    dd 0xd5160107, 0x02020f03    ; 020e0: v_max_num_f32_e64 v7, |v3|, v7
    dd 0xdacc0000, 0x1200070d    ; 020e8: ds_bpermute_b32 v18, v13, v7
    dd 0xbfc60000    ; 020f0: s_wait_dscnt 0x0
    dd 0x2c0e2507    ; 020f4: v_max_num_f32_e32 v7, v7, v18
    dd 0xdacc0000, 0x1200070e    ; 020f8: ds_bpermute_b32 v18, v14, v7
    dd 0xbfc60000    ; 02100: s_wait_dscnt 0x0
    dd 0x2c0e2507    ; 02104: v_max_num_f32_e32 v7, v7, v18
    dd 0xdacc0000, 0x1200070f    ; 02108: ds_bpermute_b32 v18, v15, v7
    dd 0xbfc60000    ; 02110: s_wait_dscnt 0x0
    dd 0x2c0e2507    ; 02114: v_max_num_f32_e32 v7, v7, v18
    dd 0xdacc0000, 0x12000710    ; 02118: ds_bpermute_b32 v18, v16, v7
    dd 0xbfc60000    ; 02120: s_wait_dscnt 0x0
    dd 0xd62a0007, 0x03fe2507, 0x38d1b717    ; 02124: v_max3_num_f32 v7, v7, v18, 0x38d1b717
    dd 0xbf870121    ; 02130: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c12, 0x041dfeff, 0x43e00000    ; 02134: v_div_scale_f32 v18, null, 0x43e00000, 0x43e00000, v7
    dd 0xd6fc6a15, 0x041dff07, 0x43e00000    ; 02140: v_div_scale_f32 v21, vcc_lo, v7, 0x43e00000, v7
    dd 0x7e265512    ; 0214c: v_rcp_f32_e32 v19, v18
    dd 0x7e000000    ; 02150: v_nop
    dd 0xbf870095    ; 02154: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130014, 0x23ca2712    ; 02158: v_fma_f32 v20, -v18, v19, 1.0
    dd 0x56262714    ; 02160: v_fmac_f32_e32 v19, v20, v19
    dd 0xbf870091    ; 02164: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10282715    ; 02168: v_mul_f32_e32 v20, v21, v19
    dd 0xd6130016, 0x24562912    ; 0216c: v_fma_f32 v22, -v18, v20, v21
    dd 0xbf870091    ; 02174: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56282716    ; 02178: v_fmac_f32_e32 v20, v22, v19
    dd 0xd6130012, 0x24562912    ; 0217c: v_fma_f32 v18, -v18, v20, v21
    dd 0xbf8701b1    ; 02184: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6370012, 0x04522712    ; 02188: v_div_fmas_f32 v18, v18, v19, v20
    dd 0x7e280280    ; 02190: v_mov_b32_e32 v20, 0
    dd 0x7e283880    ; 02194: v_mov_b16_e32 v20.l, 0
    dd 0xd6270007, 0x041dff12, 0x43e00000    ; 02198: v_div_fixup_f32 v7, v18, 0x43e00000, v7
    dd 0xbf870091    ; 021a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0eff, 0x007fffff    ; 021a8: v_add_nc_u32_e32 v7, 0x7fffff, v7
    dd 0x320e0e97    ; 021b0: v_lshrrev_b32_e32 v7, 23, v7
    dd 0xbf870121    ; 021b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26240eff, 0x000000fe    ; 021b8: v_min_u32_e32 v18, 0xfe, v7
    dd 0x7c9a0e80    ; 021c0: v_cmp_ne_u32_e32 vcc_lo, 0, v7
    dd 0x020e2481    ; 021c4: v_cndmask_b32_e32 v7, 1, v18, vcc_lo
    dd 0xbf870121    ; 021c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30240e97    ; 021cc: v_lshlrev_b32_e32 v18, 23, v7
    dd 0x7c9a0eff, 0x000000fe    ; 021d0: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v7
    dd 0x4c2424ff, 0x7f000000    ; 021d8: v_sub_nc_u32_e32 v18, 0x7f000000, v18
    dd 0xbf870091    ; 021e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022424ff, 0x00400000    ; 021e4: v_cndmask_b32_e32 v18, 0x400000, v18, vcc_lo
    dd 0x10062503    ; 021ec: v_mul_f32_e32 v3, v3, v18
    dd 0xbf8704a1    ; 021f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6690003, 0x03fc1703, 0x43e00000    ; 021f4: v_maxmin_num_f32 v3, v3, s11, 0x43e00000
    dd 0x860b9f0a    ; 02200: s_ashr_i32 s11, s10, 31
    dd 0x5024140a    ; 02204: v_add_nc_u64_e32 v[18:19], s[10:11], v[10:11]
    dd 0xbf870002    ; 02208: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7690014, 0x02010103    ; 0220c: v_cvt_pk_fp8_f32 v20.l, v3, 0
    dd 0xee06007c, 0x0a000000, 0x00000012    ; 02214: global_store_b8 v[18:19], v20, off
    dd 0xbfc50000    ; 02220: s_wait_xcnt 0x0
    dd 0xbe8a2000    ; 02224: s_and_saveexec_b32 s10, s0
    dd 0xbfa50004    ; 02228: s_cbranch_execz 4
    dd 0x7e060214    ; 0222c: v_mov_b32_e32 v3, s20
    dd 0xee060004, 0x03800000, 0x00000403    ; 02230: global_store_b8 v3, v7, s[4:5] offset:4
    dd 0xbfc50000    ; 0223c: s_wait_xcnt 0x0
    dd 0x8c7e0a7e    ; 02240: s_or_b32 exec_lo, exec_lo, s10
    dd 0x810b8814    ; 02244: s_add_co_i32 s11, s20, 8
    dd 0x10080911    ; 02248: v_mul_f32_e32 v4, v17, v4
    dd 0x840a850b    ; 0224c: s_lshl_b32 s10, s11, 5
    dd 0xbf0aff1d, 0x000000c0    ; 02250: s_cmp_lt_u32 s29, 0xc0
    dd 0xcf212080, 0x0000000a, 0x12540613    ; 02258: v_dual_mov_b32 v19, 0 :: v_dual_bitop2_b32 v18, s10, v6 bitop3:0x54
    dd 0xbf8700a1    ; 02264: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3e242481    ; 02268: v_lshlrev_b64_e32 v[18:19], 1, v[18:19]
    dd 0xbfc60000    ; 0226c: s_wait_dscnt 0x0
    dd 0x50282410    ; 02270: v_add_nc_u64_e32 v[20:21], s[16:17], v[18:19]
    dd 0x50242406    ; 02274: v_add_nc_u64_e32 v[18:19], s[6:7], v[18:19]
    dd 0xee04807c, 0x00000003, 0x00000014    ; 02278: global_load_u16 v3, v[20:21], off
    dd 0xbfc00000    ; 02284: s_wait_loadcnt 0x0
    dd 0xcc3d0003, 0x8a020903    ; 02288: v_fma_mix_f32_bf16 v3, v3, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xbf870091    ; 02290: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100004, 0x02052103    ; 02294: v_bfe_u32 v4, v3, 16, 1
    dd 0xd6550004, 0x03fe0903, 0x00007fff    ; 0229c: v_add3_u32 v4, v3, v4, 0x7fff
    dd 0xbf870001    ; 022a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x360608ff, 0xffff0000    ; 022ac: v_and_b32_e32 v3, 0xffff0000, v4
    dd 0xee09407c, 0x02000000, 0x00000012    ; 022b4: global_store_d16_hi_b16 v[18:19], v4, off
    dd 0xbfa2001f    ; 022c0: s_cbranch_scc1 31
    dd 0x4a24040a    ; 022c4: v_add_nc_u32_e32 v18, s10, v2
    dd 0xdacc0000, 0x04000310    ; 022c8: ds_bpermute_b32 v4, v16, v3
    dd 0x3426249f    ; 022d0: v_ashrrev_i32_e32 v19, 31, v18
    dd 0xbf870001    ; 022d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520012, 0x00210512    ; 022d8: v_lshl_add_u64 v[18:19], v[18:19], 2, s[8:9]
    dd 0xee05407c, 0x00000012, 0x00000012    ; 022e0: global_load_b64 v[18:19], v[18:19], off
    dd 0xbfc80000    ; 022ec: s_wait_loadcnt_dscnt 0x0
    dd 0xc8c60913, 0x07040712    ; 022f0: v_dual_mul_f32 v7, v19, v4 :: v_dual_mul_f32 v4, v18, v3
    dd 0xbfc50000    ; 022f8: s_wait_xcnt 0x0
    dd 0xbe8c2003    ; 022fc: s_and_saveexec_b32 s12, s3
    dd 0xbf870009    ; 02300: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0c0c7e    ; 02304: s_xor_b32 s12, exec_lo, s12
    dd 0xbf870001    ; 02308: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06060f04    ; 0230c: v_add_f32_e32 v3, v4, v7
    dd 0xbe8c300c    ; 02310: s_and_not1_saveexec_b32 s12, s12
    dd 0x08060f04    ; 02314: v_sub_f32_e32 v3, v4, v7
    dd 0x8c7e0c7e    ; 02318: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbf870091    ; 0231c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100004, 0x02052103    ; 02320: v_bfe_u32 v4, v3, 16, 1
    dd 0xd6550003, 0x03fe0903, 0x00007fff    ; 02328: v_add3_u32 v3, v3, v4, 0x7fff
    dd 0xbf870001    ; 02334: s_delay_alu instid0(VALU_DEP_1)
    dd 0x360606ff, 0xffff0000    ; 02338: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x8b0c7e12    ; 02340: s_and_b32 s12, s18, exec_lo
    dd 0xbf8704a1    ; 02344: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x360806ff, 0x7fffffff    ; 02348: v_and_b32_e32 v4, 0x7fffffff, v3
    dd 0x980c8081    ; 02350: s_cselect_b32 s12, 1, 0
    dd 0xbf07810c    ; 02354: s_cmp_lg_u32 s12, 1
    dd 0xbe8c00c1    ; 02358: s_mov_b32 s12, -1
    dd 0xbfa20084    ; 0235c: s_cbranch_scc1 132
    dd 0xdacc0000, 0x0700040d    ; 02360: ds_bpermute_b32 v7, v13, v4
    dd 0xbfc60000    ; 02368: s_wait_dscnt 0x0
    dd 0xd5160107, 0x02020f03    ; 0236c: v_max_num_f32_e64 v7, |v3|, v7
    dd 0xdacc0000, 0x1200070e    ; 02374: ds_bpermute_b32 v18, v14, v7
    dd 0xbfc60000    ; 0237c: s_wait_dscnt 0x0
    dd 0x2c0e2507    ; 02380: v_max_num_f32_e32 v7, v7, v18
    dd 0xdacc0000, 0x1200070f    ; 02384: ds_bpermute_b32 v18, v15, v7
    dd 0xbfc60000    ; 0238c: s_wait_dscnt 0x0
    dd 0x2c0e2507    ; 02390: v_max_num_f32_e32 v7, v7, v18
    dd 0xdacc0000, 0x12000710    ; 02394: ds_bpermute_b32 v18, v16, v7
    dd 0xbfc60000    ; 0239c: s_wait_dscnt 0x0
    dd 0xd62a0007, 0x03fe2507, 0x3c400000    ; 023a0: v_max3_num_f32 v7, v7, v18, 0x3c400000
    dd 0xbf870121    ; 023ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c12, 0x041dfeff, 0x40c00000    ; 023b0: v_div_scale_f32 v18, null, 0x40c00000, 0x40c00000, v7
    dd 0xd6fc6a15, 0x041dff07, 0x40c00000    ; 023bc: v_div_scale_f32 v21, vcc_lo, v7, 0x40c00000, v7
    dd 0x7e265512    ; 023c8: v_rcp_f32_e32 v19, v18
    dd 0x7e000000    ; 023cc: v_nop
    dd 0xbf870095    ; 023d0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130014, 0x23ca2712    ; 023d4: v_fma_f32 v20, -v18, v19, 1.0
    dd 0x56262714    ; 023dc: v_fmac_f32_e32 v19, v20, v19
    dd 0xbf870091    ; 023e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10282715    ; 023e4: v_mul_f32_e32 v20, v21, v19
    dd 0xd6130016, 0x24562912    ; 023e8: v_fma_f32 v22, -v18, v20, v21
    dd 0xbf870091    ; 023f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56282716    ; 023f4: v_fmac_f32_e32 v20, v22, v19
    dd 0xd6130012, 0x24562912    ; 023f8: v_fma_f32 v18, -v18, v20, v21
    dd 0xbf870091    ; 02400: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370012, 0x04522712    ; 02404: v_div_fmas_f32 v18, v18, v19, v20
    dd 0xd6270012, 0x041dff12, 0x40c00000    ; 0240c: v_div_fixup_f32 v18, v18, 0x40c00000, v7
    dd 0x7e0e0280    ; 02418: v_mov_b32_e32 v7, 0
    dd 0x7e0e3880    ; 0241c: v_mov_b16_e32 v7.l, 0
    dd 0xbf870093    ; 02420: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2a2424ff, 0x43e00000    ; 02424: v_min_num_f32_e32 v18, 0x43e00000, v18
    dd 0xd7690007, 0x02010112    ; 0242c: v_cvt_pk_fp8_f32 v7.l, v18, 0
    dd 0xbf870091    ; 02434: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e24d907    ; 02438: v_cvt_f32_fp8_e32 v18, v7
    dd 0x102624ff, 0x3e800000    ; 0243c: v_mul_f32_e32 v19, 0x3e800000, v18
    dd 0x102824ff, 0x3f400000    ; 02444: v_mul_f32_e32 v20, 0x3f400000, v18
    dd 0x102a24ff, 0x3fa00000    ; 0244c: v_mul_f32_e32 v21, 0x3fa00000, v18
    dd 0x102c24ff, 0x3fe00000    ; 02454: v_mul_f32_e32 v22, 0x3fe00000, v18
    dd 0x102e24ff, 0x40200000    ; 0245c: v_mul_f32_e32 v23, 0x40200000, v18
    dd 0xd414010c, 0x02022703    ; 02464: v_cmp_gt_f32_e64 s12, |v3|, v19
    dd 0x103024ff, 0x40600000    ; 0246c: v_mul_f32_e32 v24, 0x40600000, v18
    dd 0xd414016a, 0x02022b03    ; 02474: v_cmp_gt_f32_e64 vcc_lo, |v3|, v21
    dd 0x102424ff, 0x40a00000    ; 0247c: v_mul_f32_e32 v18, 0x40a00000, v18
    dd 0xbf8700a4    ; 02484: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010013, 0x00310280    ; 02488: v_cndmask_b32_e64 v19, 0, 1, s12
    dd 0xd416010c, 0x02022903    ; 02490: v_cmp_ge_f32_e64 s12, |v3|, v20
    dd 0xd5010014, 0x00310280    ; 02498: v_cndmask_b32_e64 v20, 0, 1, s12
    dd 0xd416010c, 0x02022d03    ; 024a0: v_cmp_ge_f32_e64 s12, |v3|, v22
    dd 0xbf870112    ; 024a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c13, 0x01aa2913    ; 024ac: v_add_co_ci_u32_e64 v19, null, v19, v20, vcc_lo
    dd 0xd5010016, 0x00310280    ; 024b4: v_cndmask_b32_e64 v22, 0, 1, s12
    dd 0xd416010c, 0x02023103    ; 024bc: v_cmp_ge_f32_e64 s12, |v3|, v24
    dd 0xd414016a, 0x02022f03    ; 024c4: v_cmp_gt_f32_e64 vcc_lo, |v3|, v23
    dd 0xbf870112    ; 024cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010014, 0x00310280    ; 024d0: v_cndmask_b32_e64 v20, 0, 1, s12
    dd 0xd5207c13, 0x01aa2d13    ; 024d8: v_add_co_ci_u32_e64 v19, null, v19, v22, vcc_lo
    dd 0xd414016a, 0x02022503    ; 024e0: v_cmp_gt_f32_e64 vcc_lo, |v3|, v18
    dd 0xbf8700a1    ; 024e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5207c12, 0x01aa2913    ; 024ec: v_add_co_ci_u32_e64 v18, null, v19, v20, vcc_lo
    dd 0x3226069c    ; 024f4: v_lshrrev_b32_e32 v19, 28, v3
    dd 0xd6570012, 0x04491113    ; 024f8: v_and_or_b32 v18, v19, 8, v18
    dd 0xdacc0000, 0x13001210    ; 02500: ds_bpermute_b32 v19, v16, v18
    dd 0xbe8c2001    ; 02508: s_and_saveexec_b32 s12, s1
    dd 0xbfa5000a    ; 0250c: s_cbranch_execz 10
    dd 0x840e840b    ; 02510: s_lshl_b32 s14, s11, 4
    dd 0xbfc60000    ; 02514: s_wait_dscnt 0x0
    dd 0xd6560012, 0x04490913    ; 02518: v_lshl_or_b32 v18, v19, 4, v18
    dd 0x860f9f0e    ; 02520: s_ashr_i32 s15, s14, 31
    dd 0xbf870009    ; 02524: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x5028100e    ; 02528: v_add_nc_u64_e32 v[20:21], s[14:15], v[8:9]
    dd 0xee06007c, 0x09000000, 0x00000014    ; 0252c: global_store_b8 v[20:21], v18, off
    dd 0xbfc50000    ; 02538: s_wait_xcnt 0x0
    dd 0x8c7e0c7e    ; 0253c: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe8c2002    ; 02540: s_and_saveexec_b32 s12, s2
    dd 0xbfa50007    ; 02544: s_cbranch_execz 7
    dd 0x840e810b    ; 02548: s_lshl_b32 s14, s11, 1
    dd 0xbe8f0080    ; 0254c: s_mov_b32 s15, 0
    dd 0xbfc60000    ; 02550: s_wait_dscnt 0x0
    dd 0x5024000e    ; 02554: v_add_nc_u64_e32 v[18:19], s[14:15], v[0:1]
    dd 0xee06007c, 0x03800000, 0x00000012    ; 02558: global_store_b8 v[18:19], v7, off
    dd 0xbfc50000    ; 02564: s_wait_xcnt 0x0
    dd 0x8c7e0c7e    ; 02568: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe8c0080    ; 0256c: s_mov_b32 s12, 0
    dd 0xbf870009    ; 02570: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a0c7e    ; 02574: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbfa3005f    ; 02578: s_cbranch_vccz 95
    dd 0xdacc0000, 0x0400040c    ; 0257c: ds_bpermute_b32 v4, v12, v4
    dd 0xbe8b00ff, 0xc3e00000    ; 02584: s_mov_b32 s11, 0xc3e00000
    dd 0xbfc60000    ; 0258c: s_wait_dscnt 0x0
    dd 0xd5160104, 0x02020903    ; 02590: v_max_num_f32_e64 v4, |v3|, v4
    dd 0xdacc0000, 0x0700040d    ; 02598: ds_bpermute_b32 v7, v13, v4
    dd 0xbfc60000    ; 025a0: s_wait_dscnt 0x0
    dd 0x2c080f04    ; 025a4: v_max_num_f32_e32 v4, v4, v7
    dd 0xdacc0000, 0x0700040e    ; 025a8: ds_bpermute_b32 v7, v14, v4
    dd 0xbfc60000    ; 025b0: s_wait_dscnt 0x0
    dd 0x2c080f04    ; 025b4: v_max_num_f32_e32 v4, v4, v7
    dd 0xdacc0000, 0x0700040f    ; 025b8: ds_bpermute_b32 v7, v15, v4
    dd 0xbfc60000    ; 025c0: s_wait_dscnt 0x0
    dd 0x2c080f04    ; 025c4: v_max_num_f32_e32 v4, v4, v7
    dd 0xdacc0000, 0x07000410    ; 025c8: ds_bpermute_b32 v7, v16, v4
    dd 0xbfc60000    ; 025d0: s_wait_dscnt 0x0
    dd 0xd62a0004, 0x03fe0f04, 0x38d1b717    ; 025d4: v_max3_num_f32 v4, v4, v7, 0x38d1b717
    dd 0xbf870121    ; 025e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c07, 0x0411feff, 0x43e00000    ; 025e4: v_div_scale_f32 v7, null, 0x43e00000, 0x43e00000, v4
    dd 0xd6fc6a14, 0x0411ff04, 0x43e00000    ; 025f0: v_div_scale_f32 v20, vcc_lo, v4, 0x43e00000, v4
    dd 0x7e245507    ; 025fc: v_rcp_f32_e32 v18, v7
    dd 0x7e000000    ; 02600: v_nop
    dd 0xbf870095    ; 02604: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130013, 0x23ca2507    ; 02608: v_fma_f32 v19, -v7, v18, 1.0
    dd 0x56242513    ; 02610: v_fmac_f32_e32 v18, v19, v18
    dd 0xbf870091    ; 02614: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10262514    ; 02618: v_mul_f32_e32 v19, v20, v18
    dd 0xd6130015, 0x24522707    ; 0261c: v_fma_f32 v21, -v7, v19, v20
    dd 0xbf870091    ; 02624: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56262515    ; 02628: v_fmac_f32_e32 v19, v21, v18
    dd 0xd6130007, 0x24522707    ; 0262c: v_fma_f32 v7, -v7, v19, v20
    dd 0xbf870091    ; 02634: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370007, 0x044e2507    ; 02638: v_div_fmas_f32 v7, v7, v18, v19
    dd 0xd6270004, 0x0411ff07, 0x43e00000    ; 02640: v_div_fixup_f32 v4, v7, 0x43e00000, v4
    dd 0xbf870091    ; 0264c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0808ff, 0x007fffff    ; 02650: v_add_nc_u32_e32 v4, 0x7fffff, v4
    dd 0x32080897    ; 02658: v_lshrrev_b32_e32 v4, 23, v4
    dd 0xbf870121    ; 0265c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260e08ff, 0x000000fe    ; 02660: v_min_u32_e32 v7, 0xfe, v4
    dd 0x7c9a0880    ; 02668: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0x02080e81    ; 0266c: v_cndmask_b32_e32 v4, 1, v7, vcc_lo
    dd 0xbf870121    ; 02670: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x300e0897    ; 02674: v_lshlrev_b32_e32 v7, 23, v4
    dd 0x7c9a08ff, 0x000000fe    ; 02678: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v4
    dd 0x4c0e0eff, 0x7f000000    ; 02680: v_sub_nc_u32_e32 v7, 0x7f000000, v7
    dd 0xbf870091    ; 02688: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020e0eff, 0x00400000    ; 0268c: v_cndmask_b32_e32 v7, 0x400000, v7, vcc_lo
    dd 0xcf0c8103, 0x00070080, 0x07000003    ; 02694: v_dual_mul_f32 v3, v3, v7 :: v_dual_mov_b32 v7, 0
    dd 0x7e0e3880    ; 026a0: v_mov_b16_e32 v7.l, 0
    dd 0xbf8704a2    ; 026a4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6690003, 0x03fc1703, 0x43e00000    ; 026a8: v_maxmin_num_f32 v3, v3, s11, 0x43e00000
    dd 0x860b9f0a    ; 026b4: s_ashr_i32 s11, s10, 31
    dd 0x5024140a    ; 026b8: v_add_nc_u64_e32 v[18:19], s[10:11], v[10:11]
    dd 0xbf870002    ; 026bc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7690007, 0x02010103    ; 026c0: v_cvt_pk_fp8_f32 v7.l, v3, 0
    dd 0xee06007c, 0x03800000, 0x00000012    ; 026c8: global_store_b8 v[18:19], v7, off
    dd 0xbfc50000    ; 026d4: s_wait_xcnt 0x0
    dd 0xbe8a2000    ; 026d8: s_and_saveexec_b32 s10, s0
    dd 0xbfa50004    ; 026dc: s_cbranch_execz 4
    dd 0x7e060214    ; 026e0: v_mov_b32_e32 v3, s20
    dd 0xee060004, 0x02000000, 0x00000803    ; 026e4: global_store_b8 v3, v4, s[4:5] offset:8
    dd 0xbfc50000    ; 026f0: s_wait_xcnt 0x0
    dd 0x8c7e0a7e    ; 026f4: s_or_b32 exec_lo, exec_lo, s10
    dd 0x810b8c14    ; 026f8: s_add_co_i32 s11, s20, 12
    dd 0x10080b11    ; 026fc: v_mul_f32_e32 v4, v17, v5
    dd 0x840a850b    ; 02700: s_lshl_b32 s10, s11, 5
    dd 0xbf0ac01d    ; 02704: s_cmp_lt_u32 s29, 64
    dd 0xcf212080, 0x0000000a, 0x06540607    ; 02708: v_dual_mov_b32 v7, 0 :: v_dual_bitop2_b32 v6, s10, v6 bitop3:0x54
    dd 0xbf8700a1    ; 02714: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3e0c0c81    ; 02718: v_lshlrev_b64_e32 v[6:7], 1, v[6:7]
    dd 0xbfc60000    ; 0271c: s_wait_dscnt 0x0
    dd 0x50240c10    ; 02720: v_add_nc_u64_e32 v[18:19], s[16:17], v[6:7]
    dd 0xee04807c, 0x00000003, 0x00000012    ; 02724: global_load_u16 v3, v[18:19], off
    dd 0xbfc00000    ; 02730: s_wait_loadcnt 0x0
    dd 0xcc3d0003, 0x8a020903    ; 02734: v_fma_mix_f32_bf16 v3, v3, v4, neg(0) op_sel_hi:[1,0,0]
    dd 0xbf870091    ; 0273c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100004, 0x02052103    ; 02740: v_bfe_u32 v4, v3, 16, 1
    dd 0xd6550011, 0x03fe0903, 0x00007fff    ; 02748: v_add3_u32 v17, v3, v4, 0x7fff
    dd 0x50080c06    ; 02754: v_add_nc_u64_e32 v[4:5], s[6:7], v[6:7]
    dd 0xbf870002    ; 02758: s_delay_alu instid0(VALU_DEP_2)
    dd 0x360622ff, 0xffff0000    ; 0275c: v_and_b32_e32 v3, 0xffff0000, v17
    dd 0xee09407c, 0x08800000, 0x00000004    ; 02764: global_store_d16_hi_b16 v[4:5], v17, off
    dd 0xbfa2001f    ; 02770: s_cbranch_scc1 31
    dd 0x4a08040a    ; 02774: v_add_nc_u32_e32 v4, s10, v2
    dd 0xdacc0000, 0x02000310    ; 02778: ds_bpermute_b32 v2, v16, v3
    dd 0x340a089f    ; 02780: v_ashrrev_i32_e32 v5, 31, v4
    dd 0xbf870001    ; 02784: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520004, 0x00210504    ; 02788: v_lshl_add_u64 v[4:5], v[4:5], 2, s[8:9]
    dd 0xee05407c, 0x00000006, 0x00000004    ; 02790: global_load_b64 v[6:7], v[4:5], off
    dd 0xbfc80000    ; 0279c: s_wait_loadcnt_dscnt 0x0
    dd 0xbfc50000    ; 027a0: s_wait_xcnt 0x0
    dd 0xc8c60507, 0x04020706    ; 027a4: v_dual_mul_f32 v4, v7, v2 :: v_dual_mul_f32 v3, v6, v3
    dd 0xbe862003    ; 027ac: s_and_saveexec_b32 s6, s3
    dd 0xbf870009    ; 027b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03067e    ; 027b4: s_xor_b32 s3, exec_lo, s6
    dd 0xbf870001    ; 027b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06040903    ; 027bc: v_add_f32_e32 v2, v3, v4
    dd 0xbe833003    ; 027c0: s_and_not1_saveexec_b32 s3, s3
    dd 0x08040903    ; 027c4: v_sub_f32_e32 v2, v3, v4
    dd 0x8c7e037e    ; 027c8: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf870091    ; 027cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100003, 0x02052102    ; 027d0: v_bfe_u32 v3, v2, 16, 1
    dd 0xd6550002, 0x03fe0702, 0x00007fff    ; 027d8: v_add3_u32 v2, v2, v3, 0x7fff
    dd 0xbf870001    ; 027e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x360604ff, 0xffff0000    ; 027e8: v_and_b32_e32 v3, 0xffff0000, v2
    dd 0x8b037e12    ; 027f0: s_and_b32 s3, s18, exec_lo
    dd 0xbf8704a1    ; 027f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x360406ff, 0x7fffffff    ; 027f8: v_and_b32_e32 v2, 0x7fffffff, v3
    dd 0x98038081    ; 02800: s_cselect_b32 s3, 1, 0
    dd 0xbf078103    ; 02804: s_cmp_lg_u32 s3, 1
    dd 0xbe8300c1    ; 02808: s_mov_b32 s3, -1
    dd 0xbfa20084    ; 0280c: s_cbranch_scc1 132
    dd 0xdacc0000, 0x0400020d    ; 02810: ds_bpermute_b32 v4, v13, v2
    dd 0xbfc60000    ; 02818: s_wait_dscnt 0x0
    dd 0xd5160104, 0x02020903    ; 0281c: v_max_num_f32_e64 v4, |v3|, v4
    dd 0xdacc0000, 0x0500040e    ; 02824: ds_bpermute_b32 v5, v14, v4
    dd 0xbfc60000    ; 0282c: s_wait_dscnt 0x0
    dd 0x2c080b04    ; 02830: v_max_num_f32_e32 v4, v4, v5
    dd 0xdacc0000, 0x0500040f    ; 02834: ds_bpermute_b32 v5, v15, v4
    dd 0xbfc60000    ; 0283c: s_wait_dscnt 0x0
    dd 0x2c080b04    ; 02840: v_max_num_f32_e32 v4, v4, v5
    dd 0xdacc0000, 0x05000410    ; 02844: ds_bpermute_b32 v5, v16, v4
    dd 0xbfc60000    ; 0284c: s_wait_dscnt 0x0
    dd 0xd62a0004, 0x03fe0b04, 0x3c400000    ; 02850: v_max3_num_f32 v4, v4, v5, 0x3c400000
    dd 0xbf870121    ; 0285c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c05, 0x0411feff, 0x40c00000    ; 02860: v_div_scale_f32 v5, null, 0x40c00000, 0x40c00000, v4
    dd 0xd6fc6a11, 0x0411ff04, 0x40c00000    ; 0286c: v_div_scale_f32 v17, vcc_lo, v4, 0x40c00000, v4
    dd 0x7e0c5505    ; 02878: v_rcp_f32_e32 v6, v5
    dd 0x7e000000    ; 0287c: v_nop
    dd 0xbf870095    ; 02880: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x23ca0d05    ; 02884: v_fma_f32 v7, -v5, v6, 1.0
    dd 0x560c0d07    ; 0288c: v_fmac_f32_e32 v6, v7, v6
    dd 0xbf870091    ; 02890: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100e0d11    ; 02894: v_mul_f32_e32 v7, v17, v6
    dd 0xd6130012, 0x24460f05    ; 02898: v_fma_f32 v18, -v5, v7, v17
    dd 0xbf870091    ; 028a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560e0d12    ; 028a4: v_fmac_f32_e32 v7, v18, v6
    dd 0xd6130005, 0x24460f05    ; 028a8: v_fma_f32 v5, -v5, v7, v17
    dd 0xbf870091    ; 028b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370005, 0x041e0d05    ; 028b4: v_div_fmas_f32 v5, v5, v6, v7
    dd 0xd6270005, 0x0411ff05, 0x40c00000    ; 028bc: v_div_fixup_f32 v5, v5, 0x40c00000, v4
    dd 0x7e080280    ; 028c8: v_mov_b32_e32 v4, 0
    dd 0x7e083880    ; 028cc: v_mov_b16_e32 v4.l, 0
    dd 0xbf870093    ; 028d0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2a0a0aff, 0x43e00000    ; 028d4: v_min_num_f32_e32 v5, 0x43e00000, v5
    dd 0xd7690004, 0x02010105    ; 028dc: v_cvt_pk_fp8_f32 v4.l, v5, 0
    dd 0xbf870091    ; 028e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e0ad904    ; 028e8: v_cvt_f32_fp8_e32 v5, v4
    dd 0x100c0aff, 0x3e800000    ; 028ec: v_mul_f32_e32 v6, 0x3e800000, v5
    dd 0x100e0aff, 0x3f400000    ; 028f4: v_mul_f32_e32 v7, 0x3f400000, v5
    dd 0x10220aff, 0x3fa00000    ; 028fc: v_mul_f32_e32 v17, 0x3fa00000, v5
    dd 0x10240aff, 0x3fe00000    ; 02904: v_mul_f32_e32 v18, 0x3fe00000, v5
    dd 0x10260aff, 0x40200000    ; 0290c: v_mul_f32_e32 v19, 0x40200000, v5
    dd 0xd4140103, 0x02020d03    ; 02914: v_cmp_gt_f32_e64 s3, |v3|, v6
    dd 0x10280aff, 0x40600000    ; 0291c: v_mul_f32_e32 v20, 0x40600000, v5
    dd 0xd414016a, 0x02022303    ; 02924: v_cmp_gt_f32_e64 vcc_lo, |v3|, v17
    dd 0x100a0aff, 0x40a00000    ; 0292c: v_mul_f32_e32 v5, 0x40a00000, v5
    dd 0xbf8700a4    ; 02934: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x000d0280    ; 02938: v_cndmask_b32_e64 v6, 0, 1, s3
    dd 0xd4160103, 0x02020f03    ; 02940: v_cmp_ge_f32_e64 s3, |v3|, v7
    dd 0xd5010007, 0x000d0280    ; 02948: v_cndmask_b32_e64 v7, 0, 1, s3
    dd 0xd4160103, 0x02022503    ; 02950: v_cmp_ge_f32_e64 s3, |v3|, v18
    dd 0xbf870112    ; 02958: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5207c06, 0x01aa0f06    ; 0295c: v_add_co_ci_u32_e64 v6, null, v6, v7, vcc_lo
    dd 0xd5010012, 0x000d0280    ; 02964: v_cndmask_b32_e64 v18, 0, 1, s3
    dd 0xd4160103, 0x02022903    ; 0296c: v_cmp_ge_f32_e64 s3, |v3|, v20
    dd 0xd414016a, 0x02022703    ; 02974: v_cmp_gt_f32_e64 vcc_lo, |v3|, v19
    dd 0xbf870112    ; 0297c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010007, 0x000d0280    ; 02980: v_cndmask_b32_e64 v7, 0, 1, s3
    dd 0xd5207c06, 0x01aa2506    ; 02988: v_add_co_ci_u32_e64 v6, null, v6, v18, vcc_lo
    dd 0xd414016a, 0x02020b03    ; 02990: v_cmp_gt_f32_e64 vcc_lo, |v3|, v5
    dd 0xbf8700a1    ; 02998: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5207c05, 0x01aa0f06    ; 0299c: v_add_co_ci_u32_e64 v5, null, v6, v7, vcc_lo
    dd 0x320c069c    ; 029a4: v_lshrrev_b32_e32 v6, 28, v3
    dd 0xd6570005, 0x04151106    ; 029a8: v_and_or_b32 v5, v6, 8, v5
    dd 0xdacc0000, 0x06000510    ; 029b0: ds_bpermute_b32 v6, v16, v5
    dd 0xbe832001    ; 029b8: s_and_saveexec_b32 s3, s1
    dd 0xbfa5000a    ; 029bc: s_cbranch_execz 10
    dd 0x8406840b    ; 029c0: s_lshl_b32 s6, s11, 4
    dd 0xbfc60000    ; 029c4: s_wait_dscnt 0x0
    dd 0xd6560005, 0x04150906    ; 029c8: v_lshl_or_b32 v5, v6, 4, v5
    dd 0x86079f06    ; 029d0: s_ashr_i32 s7, s6, 31
    dd 0xbf870009    ; 029d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x50101006    ; 029d8: v_add_nc_u64_e32 v[8:9], s[6:7], v[8:9]
    dd 0xee06007c, 0x02800000, 0x00000008    ; 029dc: global_store_b8 v[8:9], v5, off
    dd 0xbfc50000    ; 029e8: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 029ec: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe812002    ; 029f0: s_and_saveexec_b32 s1, s2
    dd 0xbfa50007    ; 029f4: s_cbranch_execz 7
    dd 0x8402810b    ; 029f8: s_lshl_b32 s2, s11, 1
    dd 0xbe830080    ; 029fc: s_mov_b32 s3, 0
    dd 0xbf870009    ; 02a00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x50000002    ; 02a04: v_add_nc_u64_e32 v[0:1], s[2:3], v[0:1]
    dd 0xee06007c, 0x02000000, 0x00000000    ; 02a08: global_store_b8 v[0:1], v4, off
    dd 0xbfc50000    ; 02a14: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 02a18: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe830080    ; 02a1c: s_mov_b32 s3, 0
    dd 0xbf870009    ; 02a20: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a037e    ; 02a24: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa3005b    ; 02a28: s_cbranch_vccz 91
    dd 0xdacc0000, 0x0000020c    ; 02a2c: ds_bpermute_b32 v0, v12, v2
    dd 0xbe8100ff, 0xc3e00000    ; 02a34: s_mov_b32 s1, 0xc3e00000
    dd 0x860b9f0a    ; 02a3c: s_ashr_i32 s11, s10, 31
    dd 0xbfc60000    ; 02a40: s_wait_dscnt 0x0
    dd 0xd5160100, 0x02020103    ; 02a44: v_max_num_f32_e64 v0, |v3|, v0
    dd 0xdacc0000, 0x0100000d    ; 02a4c: ds_bpermute_b32 v1, v13, v0
    dd 0xbfc60000    ; 02a54: s_wait_dscnt 0x0
    dd 0x2c000300    ; 02a58: v_max_num_f32_e32 v0, v0, v1
    dd 0xdacc0000, 0x0100000e    ; 02a5c: ds_bpermute_b32 v1, v14, v0
    dd 0xbfc60000    ; 02a64: s_wait_dscnt 0x0
    dd 0x2c000300    ; 02a68: v_max_num_f32_e32 v0, v0, v1
    dd 0xdacc0000, 0x0100000f    ; 02a6c: ds_bpermute_b32 v1, v15, v0
    dd 0xbfc60000    ; 02a74: s_wait_dscnt 0x0
    dd 0x2c000300    ; 02a78: v_max_num_f32_e32 v0, v0, v1
    dd 0xdacc0000, 0x01000010    ; 02a7c: ds_bpermute_b32 v1, v16, v0
    dd 0xbfc60000    ; 02a84: s_wait_dscnt 0x0
    dd 0xd62a0000, 0x03fe0300, 0x38d1b717    ; 02a88: v_max3_num_f32 v0, v0, v1, 0x38d1b717
    dd 0xbf870121    ; 02a94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c01, 0x0401feff, 0x43e00000    ; 02a98: v_div_scale_f32 v1, null, 0x43e00000, 0x43e00000, v0
    dd 0xd6fc6a05, 0x0401ff00, 0x43e00000    ; 02aa4: v_div_scale_f32 v5, vcc_lo, v0, 0x43e00000, v0
    dd 0x7e045501    ; 02ab0: v_rcp_f32_e32 v2, v1
    dd 0x7e000000    ; 02ab4: v_nop
    dd 0xbf870095    ; 02ab8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x23ca0501    ; 02abc: v_fma_f32 v4, -v1, v2, 1.0
    dd 0x56040504    ; 02ac4: v_fmac_f32_e32 v2, v4, v2
    dd 0xbf870091    ; 02ac8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080505    ; 02acc: v_mul_f32_e32 v4, v5, v2
    dd 0xd6130006, 0x24160901    ; 02ad0: v_fma_f32 v6, -v1, v4, v5
    dd 0xbf870091    ; 02ad8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56080506    ; 02adc: v_fmac_f32_e32 v4, v6, v2
    dd 0xd6130001, 0x24160901    ; 02ae0: v_fma_f32 v1, -v1, v4, v5
    dd 0xbf8701b1    ; 02ae8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6370001, 0x04120501    ; 02aec: v_div_fmas_f32 v1, v1, v2, v4
    dd 0x7e080280    ; 02af4: v_mov_b32_e32 v4, 0
    dd 0x7e083880    ; 02af8: v_mov_b16_e32 v4.l, 0
    dd 0xd6270000, 0x0401ff01, 0x43e00000    ; 02afc: v_div_fixup_f32 v0, v1, 0x43e00000, v0
    dd 0xbf870091    ; 02b08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0000ff, 0x007fffff    ; 02b0c: v_add_nc_u32_e32 v0, 0x7fffff, v0
    dd 0x32000097    ; 02b14: v_lshrrev_b32_e32 v0, 23, v0
    dd 0xbf870121    ; 02b18: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260200ff, 0x000000fe    ; 02b1c: v_min_u32_e32 v1, 0xfe, v0
    dd 0x7c9a0080    ; 02b24: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x02000281    ; 02b28: v_cndmask_b32_e32 v0, 1, v1, vcc_lo
    dd 0xbf870121    ; 02b2c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30020097    ; 02b30: v_lshlrev_b32_e32 v1, 23, v0
    dd 0x7c9a00ff, 0x000000fe    ; 02b34: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v0
    dd 0x4c0202ff, 0x7f000000    ; 02b3c: v_sub_nc_u32_e32 v1, 0x7f000000, v1
    dd 0xbf870091    ; 02b44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020202ff, 0x00400000    ; 02b48: v_cndmask_b32_e32 v1, 0x400000, v1, vcc_lo
    dd 0x10020303    ; 02b50: v_mul_f32_e32 v1, v3, v1
    dd 0x5004140a    ; 02b54: v_add_nc_u64_e32 v[2:3], s[10:11], v[10:11]
    dd 0xbf870092    ; 02b58: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6690001, 0x03fc0301, 0x43e00000    ; 02b5c: v_maxmin_num_f32 v1, v1, s1, 0x43e00000
    dd 0xd7690004, 0x02010101    ; 02b68: v_cvt_pk_fp8_f32 v4.l, v1, 0
    dd 0xee06007c, 0x02000000, 0x00000002    ; 02b70: global_store_b8 v[2:3], v4, off
    dd 0xbfc50000    ; 02b7c: s_wait_xcnt 0x0
    dd 0xbe812000    ; 02b80: s_and_saveexec_b32 s1, s0
    dd 0xbfa50004    ; 02b84: s_cbranch_execz 4
    dd 0x7e020214    ; 02b88: v_mov_b32_e32 v1, s20
    dd 0xee060004, 0x00000000, 0x00000c01    ; 02b8c: global_store_b8 v1, v0, s[4:5] offset:12
    dd 0xbfb00000    ; 02b98: s_endpgm
    dd 0xbe9500c1    ; 02b9c: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02ba0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02ba4: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02ba8: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02bac: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f7c4    ; 02bb0: s_cbranch_scc0 63428
    dd 0xbfa0f7c8    ; 02bb4: s_branch 63432
    dd 0xbe9500c1    ; 02bb8: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02bbc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02bc0: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02bc4: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02bc8: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f7d4    ; 02bcc: s_cbranch_scc0 63444
    dd 0xbfa0f7d8    ; 02bd0: s_branch 63448
    dd 0xbe9500c1    ; 02bd4: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02bd8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02bdc: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02be0: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02be4: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f82c    ; 02be8: s_cbranch_scc0 63532
    dd 0xbfa0f830    ; 02bec: s_branch 63536
    dd 0xbe9500c1    ; 02bf0: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02bf4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02bf8: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02bfc: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02c00: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f83c    ; 02c04: s_cbranch_scc0 63548
    dd 0xbfa0f840    ; 02c08: s_branch 63552
    dd 0xbe9500c1    ; 02c0c: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02c10: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02c14: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02c18: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02c1c: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f893    ; 02c20: s_cbranch_scc0 63635
    dd 0xbfa0f897    ; 02c24: s_branch 63639
    dd 0xbe9500c1    ; 02c28: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02c2c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02c30: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02c34: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02c38: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f8a3    ; 02c3c: s_cbranch_scc0 63651
    dd 0xbfa0f8a7    ; 02c40: s_branch 63655
    dd 0xbe8000c1    ; 02c44: s_mov_b32 s0, -1
    dd 0xbf8704a9    ; 02c48: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b007e00    ; 02c4c: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 02c50: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 02c54: s_cmp_lg_u32 s0, 1
    dd 0xbfa1f8fb    ; 02c58: s_cbranch_scc0 63739
    dd 0xbfa0f8ff    ; 02c5c: s_branch 63743
    dd 0xbe8000c1    ; 02c60: s_mov_b32 s0, -1
    dd 0xbf8704a9    ; 02c64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b007e00    ; 02c68: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 02c6c: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 02c70: s_cmp_lg_u32 s0, 1
    dd 0xbfa1f90b    ; 02c74: s_cbranch_scc0 63755
    dd 0xbfa0f90f    ; 02c78: s_branch 63759
    dd 0xbe9500c1    ; 02c7c: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02c80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02c84: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02c88: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02c8c: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f748    ; 02c90: s_cbranch_scc0 63304
    dd 0xbfa0f74c    ; 02c94: s_branch 63308
    dd 0xbe9500c1    ; 02c98: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02c9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02ca0: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02ca4: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02ca8: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f758    ; 02cac: s_cbranch_scc0 63320
    dd 0xbfa0f75c    ; 02cb0: s_branch 63324
    dd 0xbe9500c1    ; 02cb4: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02cb8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02cbc: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02cc0: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02cc4: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f7b6    ; 02cc8: s_cbranch_scc0 63414
    dd 0xbfa0f7ba    ; 02ccc: s_branch 63418
    dd 0xbe9500c1    ; 02cd0: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02cd4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02cd8: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02cdc: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02ce0: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f7c7    ; 02ce4: s_cbranch_scc0 63431
    dd 0xbfa0f7cb    ; 02ce8: s_branch 63435
    dd 0xbe9500c1    ; 02cec: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02cf0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02cf4: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02cf8: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02cfc: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f81e    ; 02d00: s_cbranch_scc0 63518
    dd 0xbfa0f822    ; 02d04: s_branch 63522
    dd 0xbe9500c1    ; 02d08: s_mov_b32 s21, -1
    dd 0xbf8704a9    ; 02d0c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b157e15    ; 02d10: s_and_b32 s21, s21, exec_lo
    dd 0x98158081    ; 02d14: s_cselect_b32 s21, 1, 0
    dd 0xbf078115    ; 02d18: s_cmp_lg_u32 s21, 1
    dd 0xbfa1f82e    ; 02d1c: s_cbranch_scc0 63534
    dd 0xbfa0f832    ; 02d20: s_branch 63538
    dd 0xbe8000c1    ; 02d24: s_mov_b32 s0, -1
    dd 0xbf8704a9    ; 02d28: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b007e00    ; 02d2c: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 02d30: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 02d34: s_cmp_lg_u32 s0, 1
    dd 0xbfa1f885    ; 02d38: s_cbranch_scc0 63621
    dd 0xbfa0f889    ; 02d3c: s_branch 63625
    dd 0xbe8000c1    ; 02d40: s_mov_b32 s0, -1
    dd 0xbf8704a9    ; 02d44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b007e00    ; 02d48: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 02d4c: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 02d50: s_cmp_lg_u32 s0, 1
    dd 0xbfa1f895    ; 02d54: s_cbranch_scc0 63637
    dd 0xbfa0f899    ; 02d58: s_branch 63641
