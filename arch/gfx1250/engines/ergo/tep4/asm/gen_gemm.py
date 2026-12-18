"""Hand-written gfx1250 BF16 decode GEMM, emitted as plasm assembly (first-principles design).

C_part[ks, m, n] = sum_{k in slice ks} X[m, k] * W[n, k]      (fp32 partials; phase 1 epilogue)

Workgroup = MT_M (all rows, 448) x 128 columns x one K slice; 4 waves, wave w owns rows
[w*MT_M/4, (w+1)*MT_M/4) x all 128 columns: (MT_M/64) x 8 WMMA 16x16 tiles, fp32 accumulators in VGPRs
256.. (banks 1-2, reached with s_set_vgpr_msb). Operands: TDM (tensor_load_to_lds) 64-deep K steps of
X rows and W rows into a 4-stage LDS ring, rows 128 B + 8 B pad (136 B stride: conflict-free
ds_load_b128 of 16 rows). Each wave issues the TDM for its quarter of the X rows and of the W rows.
Per K step k (one barrier, mid-step):
  ds_load set1 <- step k, k 32..63          | WMMA set0 (k 0..31)
  wait my TDM for step k+1; barrier          (step k+1 visible; everyone finished reading step k-1)
  TDM step k+3 -> buffer (k-1) % 4
  wait set1; ds_load set0 <- step k+1, k 0..31 | WMMA set1
No VALU in the K loop (unrolled by 4: one lane-address VGPR pair a stage); gfx1250 does not interlock VALU
VGPR writes against later VMEM/DS reads, so the few VALU results used by memory ops sit behind
s_wait_alu depctr_va_vdst(0).
MI455X 2026-12-17 (GPUs 2, 3; S = 448; fp32 partials out, no reduction yet), exact against numpy:
  wo split 4 14.4 us, qkv split 12 18.6, shup split 16 15.9, l0up split 4 39.0, lmhead 250.9
  (Gluon now: wo 18.4 with its RS push, qkv 22.5 GEMM only, shup 21.2, l0up 44.6, lmhead 265; the Gluon
  4-warp 256x256 tile runs lmhead in 205). Without TDM (compute + LDS reads only): wo 12.7, lmhead 206.7,
  i.e. ~0.81 us a 64-deep step against 0.63 ideal; the feed costs another ~18% on lmhead.
Images end in 16 KB of s_nop: without padding, builds whose krun code allocation (image + 4 KB, page rounded)
ended at code + 20 KB faulted there (permission fault, client TCP) and hung the next dispatch; the
"nowmma" / "nostore" builds and an early build on GPU 1 hit this. Compiled kernels carry s_code_end
padding, which hsaco2plasm drops (the plasm verifier rejects s_code_end).
On GPU 1 (after earlier timeouts) the production build once left whole (tile, split) blocks unwritten on
XCDs 6-7 while GPUs 2-3 were exact: re-test GPU 1 after a reset.
Next: split-K reduction + fused epilogues (bf16 / relu^2 / RS push), matrix_a_reuse on runs of WMMAs
sharing A, per-shape tiles (fewer rows a workgroup at small M, 64/192/256 columns), LM head tuning.
Kernargs: +0 C (fp32 [split, M, N]), +8 X (bf16 [M, K]), +16 W (bf16 [N, K]), +24 M, +28 N, +32 K,
+36 split. Grid = (N / 128) * split workgroups of 128 threads; requires M <= MT_M, N % 128 == 0, K % 64 == 0.
"""

import sys
from pathlib import Path

MT_M = int(sys.argv[1]) if len(sys.argv) > 1 else 448
NAME = sys.argv[2] if len(sys.argv) > 2 else f"ergo_asm_gemm_m{MT_M}"
DIAG = sys.argv[3] if len(sys.argv) > 3 else ""  # "nowmma" | "notdm" | "nostore" (timing ablations)
WR = MT_M // 4  # rows a wave
MI = WR // 16  # m tiles a wave
NJ = 8  # n tiles (128 columns)
assert WR % 16 == 0
ROWB, PADB = 128, 8
STR = ROWB + PADB  # LDS row stride
A_BYTES = MT_M * STR
B_BYTES = 128 * STR
STAGE = A_BYTES + B_BYTES
NST = 4
LDS = NST * STAGE
assert LDS <= 327680, LDS
TDM_D1_DW0 = (1 << 20) | (4 << 22) | (1 << 25)  # u8 data, pad every 32 dwords by 2 dwords

# VGPR map
V_TID, V_LR, V_HALF = 0, 1, 2
V_AL, V_BL = 3, 12  # lane LDS offsets within a stage (A rows of this wave, B rows)
V_A = [4, 5, 6, 7]  # A lane address in stage s (no VALU in the K loop: unrolled by 4)
V_B = [8, 9, 10, 11]
V_ST = 13  # epilogue store lane offset
V_T0 = 14  # temps 14..15
SET = [16, 136]  # fragment sets: A at +0 (MI*8), B at +MI*8 (64)
ACC = 256
assert MI * 8 + 64 <= 120
NACC = MI * NJ * 8
VGPRS = ACC + NACC
# SGPR map
S_C, S_X, S_W = 4, 6, 8
S_M, S_N, S_K, S_SPLIT = 10, 11, 12, 13
S_WAVE, S_TILE, S_KS, S_NK = 14, 15, 16, 17
S_ROWB, S_KT0 = 18, 19
S_AD0, S_AD1 = 20, 24  # A descriptor groups 0 (4) and 1 (8)
S_BD0, S_BD1 = 32, 40
S_ALDS, S_BLDS = 48, 49  # this wave's TDM LDS destinations within a stage
S_STG = 53  # STAGE
S_KI = 54  # loop counter: k
S_T0, S_T1 = 56, 57

out = []


def e(s=""):
    out.append(s)


mode = 0


def msb(m):
    global mode
    if m != mode:
        e(f"    G1250_S_SET_VGPR_MSB 0x{(mode << 8) | m:x}")
        mode = m


def acc_reg(i, j):
    return ACC + 8 * (i * NJ + j)


def wmma_set(p):
    if DIAG == "nowmma":
        return
    a0, b0 = SET[p], SET[p] + MI * 8
    for i in range(MI):
        for j in range(NJ):
            r = acc_reg(i, j)
            bank = r >> 8
            msb((bank << 4) | (bank << 6))  # src2 and dst bank; A, B in bank 0
            e(f"    G1250_V_WMMA_F32_16X16X32_BF16 {r & 255}, {a0 + 8 * i}, {b0 + 8 * j}, {r & 255}")
    msb(0)


WAIT_VA_VDST0 = "    G1250_S_WAIT_ALU 0x0f9f   ; depctr_va_vdst(0): VALU (WMMA) VGPR writes and reads retired"
WAIT_VA_SDST0 = "    G1250_S_WAIT_ALU 0xf19f   ; depctr_va_sdst(0)"


def ds_set(p, kh, st):
    """Fragments of set p for K half kh of the step held in LDS stage st."""
    a0, b0 = SET[p], SET[p] + MI * 8
    for i in range(MI):
        for h in range(2):
            e(f"    R4_DS_LOAD_B128 {a0 + 8 * i + 4 * h}, {V_A[st]}, {i * 16 * STR + kh * 64 + h * 16}")
    for j in range(NJ):
        for h in range(2):
            e(f"    R4_DS_LOAD_B128 {b0 + 8 * j + 4 * h}, {V_B[st]}, {j * 16 * STR + kh * 64 + h * 16}")


NLD = 2 * (MI + NJ)  # ds loads a set


def tdm_issue(st):
    """TDM of the next step into LDS stage st; advance the global addresses by 128 B."""
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {st * STAGE}")
    e(f"    R4_S_ADD_CO_U32 {S_AD0 + 1}, {S_ALDS}, {S_T0}")
    if DIAG != "notdm":
        e(f"    G1250_TENSOR_LOAD_TO_LDS {S_AD0}, {S_AD1}")
    e(f"    R4_S_ADD_CO_U32 {S_BD0 + 1}, {S_BLDS}, {S_T0}")
    if DIAG != "notdm":
        e(f"    G1250_TENSOR_LOAD_TO_LDS {S_BD0}, {S_BD1}, TDM_FLAG_TH_NT")
    for d0 in (S_AD0, S_BD0):
        e(f"    R4_S_ADD_CO_U32 {d0 + 2}, {d0 + 2}, {S_T1}")
        e(f"    R4_S_ADD_CO_CI_U32 {d0 + 3}, {d0 + 3}, R_IMM(0)")


e(f"; {NAME}.asm - generated by exp/asmgemm/gen_gemm.py (hand-written gfx1250 BF16 decode GEMM)")
e("bits 64")
e('%include "gfx1250_ext.inc"')
e("    dd LDS_BYTES")
e(f"%define LDS_BYTES {LDS}")
out.pop()
out.pop()
e(f"    dd {LDS}  ; group_segment_fixed_size")
e("    dd 0, 40, 0")
e("    dq 256")
e("    times 20 db 0")
e("    dd 0x00000a70  ; compute_pgm_rsrc3")
e("    dd 0xc00f003f  ; compute_pgm_rsrc1: 1024 VGPRs")
e("    dd 0x00000384  ; compute_pgm_rsrc2")
e("    dw 0x0408")
e("    dw 0")
e("    dd 0")
e("    times (256 - 64) db 0")
e("    G1250_S_SETREG_IMM32_B32 0x641, 1   ; hwreg(HW_REG_WAVE_MODE, 25, 1) = 1 (as the compiler does for >512 VGPRs)")
e("    R4_S_MOV_B32 2, S_TTMP9")
e(f"    R4_S_LOAD_B256 {S_C}, 0, 0")
e(f"    R4_S_LOAD_B64 {S_K}, 0, 32")
e("    R4_S_WAIT_KMCNT 0")
# wave / lane
e(f"    R4_V_LSHRREV_B32_E32 {V_T0}, R_IMM(5), {V_TID}")
e(f"    R4_V_READFIRSTLANE_B32 {S_WAVE}, {V_T0}")
e(WAIT_VA_SDST0)
e(f"    R4_V_AND_B32_E32 {V_LR}, R_IMM(15), {V_TID}")
e(f"    R4_V_LSHRREV_B32_E32 {V_HALF}, R_IMM(4), {V_TID}")
e(f"    R4_V_AND_B32_E32 {V_HALF}, R_IMM(1), {V_HALF}")
# tile / ks: tile = tgid / split, ks = tgid % split (split <= 64)
e(f"    R4_S_MOV_B32 {S_TILE}, R_IMM(0)")
e(f"    R4_S_MOV_B32 {S_KS}, 2")
e(".div:")
e(f"    R4_S_CMP_LT_U32 {S_KS}, {S_SPLIT}")
e("    R4_S_CBRANCH_SCC1 .div_done")
e(f"    R4_S_SUB_CO_U32 {S_KS}, {S_KS}, {S_SPLIT}")
e(f"    R4_S_ADD_CO_U32 {S_TILE}, {S_TILE}, R_IMM(1)")
e("    R4_S_BRANCH .div")
e(".div_done:")
# K slice: kt0 = ks * NKT / split, nk = (ks + 1) * NKT / split - kt0 (integer division by repeated subtraction)
e(f"    R4_S_LSHR_B32 {S_T0}, {S_K}, R_IMM(6)")  # NKT
e(f"    R4_S_MUL_I32 {S_T1}, {S_KS}, {S_T0}")
e(f"    R4_S_MOV_B32 {S_KT0}, R_IMM(0)")
e(".d1:")
e(f"    R4_S_CMP_LT_U32 {S_T1}, {S_SPLIT}")
e("    R4_S_CBRANCH_SCC1 .d1x")
e(f"    R4_S_SUB_CO_U32 {S_T1}, {S_T1}, {S_SPLIT}")
e(f"    R4_S_ADD_CO_U32 {S_KT0}, {S_KT0}, R_IMM(1)")
e("    R4_S_BRANCH .d1")
e(".d1x:")
e(f"    R4_S_ADD_CO_U32 {S_T1}, {S_KS}, R_IMM(1)")
e(f"    R4_S_MUL_I32 {S_T1}, {S_T1}, {S_T0}")
e(f"    R4_S_MOV_B32 {S_NK}, R_IMM(0)")
e(".d2:")
e(f"    R4_S_CMP_LT_U32 {S_T1}, {S_SPLIT}")
e("    R4_S_CBRANCH_SCC1 .d2x")
e(f"    R4_S_SUB_CO_U32 {S_T1}, {S_T1}, {S_SPLIT}")
e(f"    R4_S_ADD_CO_U32 {S_NK}, {S_NK}, R_IMM(1)")
e("    R4_S_BRANCH .d2")
e(".d2x:")
e(f"    R4_S_SUB_CO_U32 {S_NK}, {S_NK}, {S_KT0}")
e(f"    R4_S_LSHL_B32 {S_ROWB}, {S_K}, R_IMM(1)")  # K * 2
e(f"    R4_S_LSHL_B32 {S_KT0}, {S_KT0}, R_IMM(7)")  # k start bytes
# A descriptor: rows [WR w, WR w + WR) of X, clamp to M
e(f"    R4_S_MOV_B32_LIT {S_T0}, {WR}")
e(f"    R4_S_MUL_I32 {S_T0}, {S_WAVE}, {S_T0}")  # row0
e(f"    R4_S_MUL_I32 {S_T1}, {S_T0}, {S_ROWB}")
e(f"    R4_S_ADD_CO_U32 {S_AD0 + 2}, {S_X}, {S_T1}")
e(f"    R4_S_ADD_CO_CI_U32 {S_AD0 + 3}, {S_X + 1}, R_IMM(0)")
e(f"    R4_S_ADD_CO_U32 {S_AD0 + 2}, {S_AD0 + 2}, {S_KT0}")
e(f"    R4_S_ADD_CO_CI_U32 {S_AD0 + 3}, {S_AD0 + 3}, R_IMM(0)")
e(f"    R4_S_SUB_CO_U32 {S_T1}, {S_M}, {S_T0}")  # rows left (M <= MT_M, may be <= 0)
e(f"    R4_S_MOV_B32_LIT {S_T0}, {WR}")
e(f"    R4_S_CMP_LT_U32 {S_T1}, {S_T0}")
e(f"    G1250_S_CSELECT_B32 {S_T1}, {S_T1}, {S_T0}")
e(f"    R4_S_MOV_B32 {S_AD0}, R_IMM(1)")
e(f"    R4_S_MOV_B32_LIT {S_T0}, 0x01FFFFFF")
e(f"    R4_S_AND_B32 {S_AD0 + 3}, {S_AD0 + 3}, {S_T0}")
e(f"    R4_S_MOV_B32_LIT {S_T0}, 0x80000000")
e(f"    R4_S_OR_B32 {S_AD0 + 3}, {S_AD0 + 3}, {S_T0}")
e(f"    R4_S_MOV_B32_LIT {S_AD1}, 0x{TDM_D1_DW0:08x}")
e(f"    R4_S_MOV_B32_LIT {S_AD1 + 1}, {ROWB << 16}")
e(f"    R4_S_LSHL_B32 {S_AD1 + 2}, {S_T1}, R_IMM(16)")
e(f"    R4_S_MOV_B32_LIT {S_AD1 + 3}, {ROWB << 16}")
e(f"    R4_S_MOV_B32_LIT {S_AD1 + 4}, {WR}")
e(f"    R4_S_MOV_B32 {S_AD1 + 5}, {S_ROWB}")
e(f"    R4_S_MOV_B32 {S_AD1 + 6}, R_IMM(0)")
e(f"    R4_S_MOV_B32 {S_AD1 + 7}, R_IMM(0)")
# B descriptor: W rows tile*128 + 32 w .. +32
e(f"    R4_S_LSHL_B32 {S_T0}, {S_TILE}, R_IMM(7)")
e(f"    R4_S_LSHL_B32 {S_T1}, {S_WAVE}, R_IMM(5)")
e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_T0}, {S_T1}")
e(f"    R4_S_MUL_I32 {S_T1}, {S_T0}, {S_ROWB}")
e(f"    R4_S_ADD_CO_U32 {S_BD0 + 2}, {S_W}, {S_T1}")
e(f"    R4_S_ADD_CO_CI_U32 {S_BD0 + 3}, {S_W + 1}, R_IMM(0)")
e(f"    R4_S_ADD_CO_U32 {S_BD0 + 2}, {S_BD0 + 2}, {S_KT0}")
e(f"    R4_S_ADD_CO_CI_U32 {S_BD0 + 3}, {S_BD0 + 3}, R_IMM(0)")
e(f"    R4_S_MOV_B32 {S_BD0}, R_IMM(1)")
e(f"    R4_S_MOV_B32_LIT {S_T0}, 0x01FFFFFF")
e(f"    R4_S_AND_B32 {S_BD0 + 3}, {S_BD0 + 3}, {S_T0}")
e(f"    R4_S_MOV_B32_LIT {S_T0}, 0x80000000")
e(f"    R4_S_OR_B32 {S_BD0 + 3}, {S_BD0 + 3}, {S_T0}")
e(f"    R4_S_MOV_B32_LIT {S_BD1}, 0x{TDM_D1_DW0:08x}")
e(f"    R4_S_MOV_B32_LIT {S_BD1 + 1}, {ROWB << 16}")
e(f"    R4_S_MOV_B32_LIT {S_BD1 + 2}, {32 << 16}")
e(f"    R4_S_MOV_B32_LIT {S_BD1 + 3}, {ROWB << 16}")
e(f"    R4_S_MOV_B32 {S_BD1 + 4}, R_IMM(32)")
e(f"    R4_S_MOV_B32 {S_BD1 + 5}, {S_ROWB}")
e(f"    R4_S_MOV_B32 {S_BD1 + 6}, R_IMM(0)")
e(f"    R4_S_MOV_B32 {S_BD1 + 7}, R_IMM(0)")
# LDS destinations of this wave within a stage
e(f"    R4_S_MOV_B32_LIT {S_T0}, {WR * STR}")
e(f"    R4_S_MUL_I32 {S_ALDS}, {S_WAVE}, {S_T0}")
e(f"    R4_S_MOV_B32_LIT {S_T0}, {32 * STR}")
e(f"    R4_S_MUL_I32 {S_BLDS}, {S_WAVE}, {S_T0}")
e(f"    R4_S_MOV_B32_LIT {S_T0}, {A_BYTES}")
e(f"    R4_S_ADD_CO_U32 {S_BLDS}, {S_BLDS}, {S_T0}")
e(f"    R4_S_MOV_B32_LIT {S_STG}, {STAGE}")
e(f"    R4_S_MOV_B32_LIT {S_T1}, {ROWB}")
# lane offsets: A row = WR w + lr, B row = lr; + 32 half
e(f"    R4_V_LSHLREV_B32_E32 {V_T0}, R_IMM(5), {V_HALF}")
e(f"    R4_S_MOV_B32_LIT {S_T0}, {STR}")
e(f"    R4_V_MUL_LO_U32 {V_BL}, R_VSRC({V_LR}), {S_T0}")
e(f"    R4_V_ADD_NC_U32_E32 {V_BL}, R_VSRC({V_BL}), {V_T0}")
e(f"    R4_V_ADD_NC_U32_E32 {V_AL}, {S_ALDS}, {V_BL}")
e(f"    R4_S_MOV_B32_LIT {S_T0}, {A_BYTES}")
e(f"    R4_V_ADD_NC_U32_E32 {V_BL}, {S_T0}, {V_BL}")
for st in range(NST):
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {st * STAGE}")
    e(f"    R4_V_ADD_NC_U32_E32 {V_A[st]}, {S_T0}, {V_AL}")
    e(f"    R4_V_ADD_NC_U32_E32 {V_B[st]}, {S_T0}, {V_BL}")
# zero accumulators
msb(0)
for r in range(ACC, VGPRS):
    m = (r >> 8) << 6
    msb(m)
    e(f"    R4_V_MOV_B32_E32 {r & 255}, R_IMM(0)")
msb(0)
# prologue: TDM steps 0, 1, 2 (nk >= 3), wait step 0, barrier, set0 <- step 0 kh0
for st in range(3):
    tdm_issue(st)
e(WAIT_VA_VDST0)
e("    G1250_S_WAIT_TENSORCNT 4")
e("    R4_S_BARRIER")
ds_set(0, 0, 0)
e(f"    R4_S_MOV_B32 {S_KI}, R_IMM(0)")
e("    R4_S_WAIT_DSCNT 0")
# ---- main loop, unrolled by 4 (LDS stage = k % 4)
for st in range(NST):
    nx = (st + 1) % NST
    e(f".k{st}:")
    e(WAIT_VA_VDST0)  # set1 regs: last read by the previous WMMAs
    ds_set(1, 1, st)  # set1 <- step k, kh1
    wmma_set(0)
    e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_KI}, R_IMM(1)")
    e(f"    R4_S_CMP_LT_U32 {S_T0}, {S_NK}")
    e("    R4_S_CBRANCH_SCC0 .last")
    e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_KI}, R_IMM(2)")
    e(f"    R4_S_CMP_LT_U32 {S_T0}, {S_NK}")
    e(f"    R4_S_CBRANCH_SCC0 .w0_{st}")
    e("    G1250_S_WAIT_TENSORCNT 2")
    e(f"    R4_S_BRANCH .wd_{st}")
    e(f".w0_{st}:")
    e("    G1250_S_WAIT_TENSORCNT 0")
    e(f".wd_{st}:")
    e("    R4_S_BARRIER")
    e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_KI}, R_IMM(3)")
    e(f"    R4_S_CMP_LT_U32 {S_T0}, {S_NK}")
    e(f"    R4_S_CBRANCH_SCC0 .ni_{st}")
    tdm_issue((st + 3) % NST)
    e(f".ni_{st}:")
    e(WAIT_VA_VDST0)  # set0 regs: read by the WMMAs above
    ds_set(0, 0, nx)  # set0 <- step k+1, kh0
    e(f"    R4_S_WAIT_DSCNT {NLD}")  # set1 (issued first) complete
    wmma_set(1)
    e("    R4_S_WAIT_DSCNT 0")
    e(f"    R4_S_ADD_CO_U32 {S_KI}, {S_KI}, R_IMM(1)")
e("    R4_S_BRANCH .k0")
e(".last:")
e("    R4_S_WAIT_DSCNT 0")
wmma_set(1)
# ---- epilogue: fp32 partials C[ks, row, col]; row = WR w + 16 i + 8 half + v, col = 128 tile + 16 j + lr
# addresses and exec masks in SALU (no VALU between the stores)
e(f"    R4_V_LSHLREV_B32_E32 {V_T0}, R_IMM(3), {V_HALF}")
e(f"    R4_V_MUL_LO_U32 {V_ST}, R_VSRC({V_T0}), {S_N}")  # 8 half * N
e(f"    R4_S_LSHL_B32 {S_T1}, {S_TILE}, R_IMM(7)")
e(f"    R4_V_ADD_NC_U32_E32 {V_ST}, {S_T1}, {V_ST}")
e(f"    R4_V_ADD_NC_U32_E32 {V_ST}, R_VSRC({V_ST}), {V_LR}")
e(f"    R4_V_LSHLREV_B32_E32 {V_ST}, R_IMM(2), {V_ST}")
e(WAIT_VA_VDST0)
S_ROW, S_LR, S_RV, S_EX, S_SV = 58, 59, 62, 63, 64  # global row of v=0 half=0, local row, rows valid, exec
e(f"    R4_S_MOV_B32_LIT {S_T0}, {WR}")
e(f"    R4_S_MUL_I32 {S_LR}, {S_WAVE}, {S_T0}")  # local row0 of this wave
e(f"    R4_S_MUL_I32 {S_ROW}, {S_KS}, {S_M}")
e(f"    R4_S_ADD_CO_U32 {S_ROW}, {S_ROW}, {S_LR}")  # ks*M + local row0
e(f"    R4_S_MOV_B32 {S_SV}, S_EXEC_LO")
for i in range(MI):
    for v in range(8):
        r0 = 16 * i + v
        # exec: half 0 rows valid if lr0 + r0 < M; half 1 if lr0 + r0 + 8 < M
        e(
            f"    R4_S_ADD_CO_U32 {S_T0}, {S_LR}, R_IMM({r0})"
            if r0 <= 64
            else f"    R4_S_MOV_B32_LIT {S_T0}, {r0}\n    R4_S_ADD_CO_U32 {S_T0}, {S_LR}, {S_T0}"
        )
        e(f"    R4_S_MOV_B32 {S_EX}, R_IMM(0)")
        e(f"    R4_S_CMP_LT_U32 {S_T0}, {S_M}")
        e(f"    R4_S_CBRANCH_SCC0 .ex_{i}_{v}")
        e(f"    R4_S_MOV_B32_LIT {S_EX}, 0xFFFF")
        e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_T0}, R_IMM(8)")
        e(f"    R4_S_CMP_LT_U32 {S_T0}, {S_M}")
        e(f"    R4_S_CBRANCH_SCC0 .ex_{i}_{v}")
        e(f"    R4_S_MOV_B32_LIT {S_EX}, 0xFFFFFFFF")
        e(f".ex_{i}_{v}:")
        e(f"    R4_S_MOV_B32 S_EXEC_LO, {S_EX}")
        # saddr = C + (ROW + r0) * N * 4
        e(f"    R4_S_MOV_B32_LIT {S_T0}, {r0}")
        e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_ROW}, {S_T0}")
        e(f"    R4_S_MUL_I32 {S_T0}, {S_T0}, {S_N}")
        e(f"    R4_S_LSHL_B32 {S_T0}, {S_T0}, R_IMM(2)")
        e(f"    R4_S_ADD_CO_U32 60, {S_C}, {S_T0}")
        e(f"    R4_S_ADD_CO_CI_U32 61, {S_C + 1}, R_IMM(0)")
        for j in range(NJ):
            r = acc_reg(i, j) + v
            msb((r >> 8) << 2)  # vdata = src1 slot
            if DIAG != "nostore":
                e(f"    R4_GLOBAL_STORE_B32 {V_ST}, {r & 255}, 60, {64 * j}")
        msb(0)
e(f"    R4_S_MOV_B32 S_EXEC_LO, {S_SV}")
e("    R4_S_WAIT_STORECNT 0")
e("    R4_S_ENDPGM")
# instruction prefetch reads past the end of the code: a dispatch faulted (permission, client TCP) at
# code + 20 KB when krun's allocation (image + 4 KB, page rounded) ended there; pad like s_code_end does
e("    times 4096 dd 0xBF800000   ; s_nop padding (the verifier rejects s_code_end)")
src = "\n".join(out) + "\n"
OUT = Path(__file__).resolve().parent
(OUT / f"{NAME}.asm").write_text(src)
(OUT / f"{NAME}.inc").write_text(
    f"%define {NAME.upper()}_BLOCK_X 128\n%define {NAME.upper()}_LDS {LDS}\n%define {NAME.upper()}_KARG_SIZE 40\n"
    f"%define {NAME.upper()}_VGPRS 1024\n%define {NAME.upper()}_KA_C 0\n%define {NAME.upper()}_KA_X 8\n"
    f"%define {NAME.upper()}_KA_W 16\n%define {NAME.upper()}_KA_M 24\n%define {NAME.upper()}_KA_N 28\n"
    f"%define {NAME.upper()}_KA_K 32\n%define {NAME.upper()}_KA_SPLIT 36\n"
)
print(f"{NAME}: MT_M={MT_M} waves=4 rows/wave={WR} acc VGPRs={NACC} (v{ACC}..v{VGPRS - 1}) LDS={LDS}")
