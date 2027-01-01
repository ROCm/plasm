; ============================================================================
; arch/gfx1250/engines/ergo/serve/ergo_moe_pack.inc
; Host (x86-64, AVX-512) weight packer for the hand-written MoE GEMMs
; (tep4/asm/gen_moe_ksp.py PK=1, AID=0/1; SX=1 / gen_moe_pf.py --sx for
; mode 2; SX=1 CS=1 / --sx --cs for mode 3), for the serve engine loader.
;
; Input: one GPU's EP4 shard, as in the checkpoint (row-major, rows = output
; dim, low nibble = even k):
;   W  [E, N, KB] e2m1   (KB = K/2 bytes a row)
;   WS [E, N, KS] e8m0   (KS = K/32)
; Output: units of 2176 B, one per (expert, n32, kc = 128-k chunk)
; (= moe_ksp_test.pack):
;   +0    1024 B  W rows 32 n32 + 0..15, k 128 kc .. +127, 16x16 preshuffle:
;                 [c 0..3][r 0..15][16 B] = W[32 n32 + r][64 kc + 16 c ..]
;   +1024 1024 B  same for rows 32 n32 + 16..31
;   +2048  128 B  WS n32k4: [r 0..31][4 B] = WS[32 n32 + r][4 kc ..]
; Unit placement:
;   aid = 0: plain [E][N/32][K/128] (offset ((e N/32 + n32) K/128 + kc) 2176)
;   aid = 1: AID-aware layout of tep4/asm/aid_pack.py unit_offsets(E, N, K),
;            with local expert e stored at position e' = ((e mod E/2) << 1)
;            | (e div E/2) (E = 64: ((e & 31) << 1) | (e >> 5), experts
;            0..31 on AID 0). Block index B = ((e' >> 1) N/128 + nb) NSETS
;            + set runs sequentially, so the packer walks the destination in
;            order: block (128 KiB) -> granule g (16 KiB at (g >> 1) 32 KiB
;            + (g & 1) 16 KiB; n32 = 4 nb + (g >> 1), e' & 1 = (g & 1) ^
;            parity(B & 0x249)) -> slots 0..6 (kc from a per-call table).
;            Unused bytes (slot tails of the granules, unused tail-set slots)
;            are never written; the GEMM TDM loads (4 rows x 2176 B, row
;            stride 32 KiB) never read them, iod_swap only moves them.
;   aid = 2: split layout, no padding (tep4/asm/aid_pack.py sx_offsets;
;            images ergo_asm_moe_{up,dn}_sx / _px): one buffer [W region |
;            WS region], same expert position e' and block / half / phase
;            convention as aid = 1 (iod_swap over the whole buffer fixes
;            both regions). par(B) = parity(B & 0x249), m = e' >> 1,
;            h = e' & 1, R = n32 row = 4 nb + r.
;            W 2048 B a (e, R, kc) (the unit's W part) at block
;            B = (m N/128 + nb) K/1024 + kc / 8, offset (B << 17)
;            + (h ^ par(B)) 16 KiB + r 32 KiB + (kc % 8) 2048; size E N K/2.
;            WS 128 B a (e, R, kc) (the unit's scale part): stream offset
;            s = R K + kc 128 in the expert's N K/32 B, granule G = s >> 14;
;            block B = WSR / 128 KiB + m N K/2^21 + G / 4, offset (B << 17)
;            + (h ^ par(B)) 16 KiB + (G % 4) 32 KiB + s % 16 KiB.
;            WSR = E N K/2 rounded up to 2 MiB (2^30 for the Ergo shapes,
;            = the GEMMs' WS kernarg - W kernarg); size WSR + E N K/32
;            (1140850688 B for up and for down). Every byte is written.
;   aid = 3: column-split layout (track_cs; tep4/asm/aid_pack.py cs_offsets;
;            images ergo_asm_moe_{up,dn}_sx / _px built with gen_moe_ksp.py
;            CS=1 / gen_moe_pf.py --cs): the aid = 2 layout of 2E virtual
;            experts of N/2 rows, no expert permutation. Row block nb (128
;            rows 128 nb ..) of expert e is homed on AID h = (nb >> 1) & 1:
;            virtual position 2e + h (pair m = e, so both halves of a block
;            are expert e: the h = 0 and h = 1 row blocks 256 rows apart),
;            virtual block nb' = ((nb >> 2) << 1) | (nb & 1). Same size and
;            WSR as aid = 2; every byte is written. Needs N % 512 == 0.
; ergo_pack_w writes the 2048-B W part of every unit, ergo_pack_s the 128-B
; scale part; they touch disjoint bytes and may run in either order. Every
; store is one non-temporal 64-B aligned full line (vmovntdq zmm), the
; destination is never read (PCIe WC BAR friendly; on host memory NT avoids
; the RFO: ~28 vs ~21 GB/s), sfence before return.
;
; Exported labels (System V; clobber rax, rcx, rdx, r8-r11, zmm0-zmm31, k1,
; k2; preserve rbx, rbp, r12-r15; vzeroupper on return; leaf, no libc):
;   ergo_pack_w     (rdi = dst, rsi = W shard,  rdx = N, rcx = K, r8d = aid)
;   ergo_pack_s     (rdi = dst, rsi = WS shard, rdx = N, rcx = K, r8d = aid)
;   ergo_pack_size  (rdi = N, rsi = K, edx = aid) -> rax = buffer bytes
;   (aid = mode 0 / 1 / 2 / 3 above; dst = the buffer base for all modes)
;   ergo_pack_w_e / ergo_pack_s_e / ergo_pack_size_e: same with E in r9
;   (resp. rcx) instead of 64 (tests).
; Requirements: N % 128 == 0, K % 512 == 0 (aid = 1: K/512 <= 20, more
; returns without writing; E even; aid = 2: K % 4096 == 0, else returns
; without writing; E even), dst 64-B aligned (else vmovntdq #GP;
; aid = 1: 2 MiB aligned for the AID hash), dst buffer ergo_pack_size bytes,
; src any alignment. Unused bytes keep whatever was there (no zeroing needed).
; CPU: AVX-512F, POPCNT.
; ============================================================================

EPK_UNIT        equ 2176
EPK_FR_TAB      equ 0                       ; 128 dwords: set*7+slot -> kc << shift, -1 unused
EPK_FR_BE       equ 512                     ; src rows of the even granules of this set
EPK_FR_BO       equ 520                     ; src rows of the odd granules
EPK_FR_TEND     equ 528                     ; end of the used table
EPK_FR_N        equ 536
EPK_FR_E        equ 544
EPK_FR_LNS      equ 552
EPK_FR_LF       equ 560
EPK_FR_LR       equ 568
EPK_FR_LQ       equ 576
EPK_FR_B0       equ 584                     ; aid 2 (S): block index of the pair's first WS block
EPK_FR_GPE      equ 592                     ; aid 2 (S): 16 KiB WS granules an expert
EPK_FR_OFFB     equ 600                     ; aid 2 (S): src offset of expert m + E/2
EPK_FR_M        equ 608                     ; aid 2 (S): pairs left
EPK_FR_SKIP     equ 616                     ; aid 3: src skip past the h = 1 rows (aid 2: 0)
EPK_FR_RG       equ 624                     ; aid 3 (S): row groups done in this pair
EPK_FRAME       equ 632

; --- _epk_geom(eax = lns) -> eax = nsets, r10d = lf, r11d = lr, ecx = lq; clobbers edx ---
; aid_pack.geom: lf = lns / 7, lr = lns % 7, lq = lr ? 7 / lr : 4,
; nsets = 4 lf + (lr ? ceil(4 / lq) : 0)
_epk_geom:
    xor     edx, edx
    mov     ecx, 7
    div     ecx
    mov     r10d, eax
    mov     r11d, edx
    mov     ecx, 4
    xor     eax, eax
    test    r11d, r11d
    jz      .sum
    mov     eax, 7
    xor     edx, edx
    div     r11d
    mov     ecx, eax                        ; lq
    add     eax, 3
    xor     edx, edx
    div     ecx                             ; ceil(4 / lq)
.sum:
    lea     eax, [rax + r10*4]
    ret

; --- _epk_w_unit(rax = src at row 32 n32, byte 64 kc; rbx = dst unit; r8 = KB, r9 = 3 KB) ---
; 32 rows x 64 B -> 2048 B; clobbers r10, zmm16-zmm31. Each 4 rows are a
; 4x4 transpose of 16-B lanes: line (c, q) = lane c of rows 4q .. 4q+3.
_epk_w_unit:
    mov     r10, rax
%assign _q 0
%rep 8
 %if _q & 1
  %define _A zmm24
  %define _B zmm25
  %define _C zmm26
  %define _D zmm27
  %define _T0 zmm28
  %define _T1 zmm29
  %define _T2 zmm30
  %define _T3 zmm31
 %else
  %define _A zmm16
  %define _B zmm17
  %define _C zmm18
  %define _D zmm19
  %define _T0 zmm20
  %define _T1 zmm21
  %define _T2 zmm22
  %define _T3 zmm23
 %endif
    vmovdqu64   _A, [r10]
    vmovdqu64   _B, [r10 + r8]
    vmovdqu64   _C, [r10 + r8*2]
    vmovdqu64   _D, [r10 + r9]
 %if _q < 7
    lea     r10, [r10 + r8*4]
 %endif
    vshufi64x2  _T0, _A, _B, 0x44           ; a0 a1 b0 b1
    vshufi64x2  _T1, _A, _B, 0xee           ; a2 a3 b2 b3
    vshufi64x2  _T2, _C, _D, 0x44           ; c0 c1 d0 d1
    vshufi64x2  _T3, _C, _D, 0xee           ; c2 c3 d2 d3
    vshufi64x2  _A, _T0, _T2, 0x88          ; a0 b0 c0 d0
    vshufi64x2  _B, _T0, _T2, 0xdd          ; a1 b1 c1 d1
    vshufi64x2  _C, _T1, _T3, 0x88          ; a2 b2 c2 d2
    vshufi64x2  _D, _T1, _T3, 0xdd          ; a3 b3 c3 d3
 %assign _o (_q >> 2) * 1024 + (_q & 3) * 64
    vmovntdq   [rbx + _o], _A
    vmovntdq   [rbx + _o + 256], _B
    vmovntdq   [rbx + _o + 512], _C
    vmovntdq   [rbx + _o + 768], _D
 %assign _q _q + 1
%endrep
    ret

; --- _epk_s_unit(rax = src at row 32 n32, byte 4 kc; rbx = dst; r9 = 16 KS; zmm30 = r * KS) ---
; 32 rows x 4 B -> 128 B; clobbers r10, k1, k2, zmm24, zmm25.
_epk_s_unit:
    kxnorw      k1, k1, k1
    vpgatherdd  zmm24{k1}, [rax + zmm30]
    lea         r10, [rax + r9]
    kxnorw      k2, k2, k2
    vpgatherdd  zmm25{k2}, [r10 + zmm30]
    vmovntdq   [rbx], zmm24
    vmovntdq   [rbx + 64], zmm25
    ret

; one slot of a granule: rdx = src rows of the granule, r11 = granule dst, r14 = set's table row
%macro EPK_SLOT 3                           ; unit routine, slot, granule offset
    movsxd  rax, dword [r14 + 4 * %2]
    test    rax, rax
    js      %%skip
    add     rax, rdx
    lea     rbx, [r11 + %3 + %2 * EPK_UNIT]
    call    %1
%%skip:
%endmacro

%macro EPK_GRAN 2                           ; unit routine, granule offset
%assign _s 0
%rep 7
    EPK_SLOT %1, _s, %2
%assign _s _s + 1
%endrep
%endmacro

; EPK_PACK name, unit routine, row-bytes shift (K >> s), column shift (kc << s), dst offset, scale(0/1)
%macro EPK_PACK 6
%1:
    mov     r9d, 64
%1_e:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, EPK_FRAME
    mov     [rsp + EPK_FR_N], rdx
    mov     [rsp + EPK_FR_E], r9
    mov     r15, rcx                        ; K
    mov     r11d, r8d                       ; aid
    mov     r8, rcx
    shr     r8, %3                          ; r8 = row bytes
%if %6
    mov     r9, r8
    shl     r9, 4                           ; 16 KS
    mov     eax, r8d
    vpbroadcastd zmm30, eax
    vpmulld zmm30, zmm30, [rel _epk_iota]
%else
    lea     r9, [r8 + r8*2]                 ; 3 KB
%endif
    add     rdi, %5
    mov     qword [rsp + EPK_FR_SKIP], 0
    mov     qword [rsp + EPK_FR_RG], 0
    cmp     r11d, 3
    je      %%cs
    cmp     r11d, 2
    je      %%sx
    test    r11d, r11d
    jnz     %%aid

    ; ---- plain: units in source order ----
    mov     rbp, [rsp + EPK_FR_E]
    imul    rbp, rdx
    shr     rbp, 5                          ; row groups E N / 32
    jz      %%done
    mov     r14, r15
    shr     r14, 7                          ; K / 128
    jz      %%done
    mov     r13, r8
    shl     r13, 5                          ; 32 row bytes
    mov     rdx, rsi
%%p_g:
    mov     rcx, r14
    mov     rax, rdx
%%p_k:
    mov     rbx, rdi
    call    %2
    add     rdi, EPK_UNIT
    add     rax, 1 << %4
    dec     rcx
    jnz     %%p_k
    add     rdx, r13
    dec     rbp
    jnz     %%p_g
    jmp     %%done

    ; ---- AID-aware ----
%%aid:
    mov     eax, r15d
    shr     eax, 9                          ; lns = K / 512 steps a wave
    jz      %%done
    cmp     eax, 20
    ja      %%done
    mov     [rsp + EPK_FR_LNS], rax
    call    _epk_geom
    mov     [rsp + EPK_FR_LF], r10
    mov     [rsp + EPK_FR_LR], r11
    mov     [rsp + EPK_FR_LQ], rcx
    imul    eax, eax, 28
    lea     rcx, [rsp + rax]
    mov     [rsp + EPK_FR_TEND], rcx
    mov     rax, rsp
%%t_clr:
    mov     dword [rax], -1
    add     rax, 4
    cmp     rax, rcx
    jb      %%t_clr
    ; tab[set * 7 + slot] = kc << shift for kc = w lns + j (w = K quarter):
    ; j < 7 lf: set w lf + j / 7, slot j % 7; else set 4 lf + w / lq, slot (w % lq) lr + j - 7 lf
    xor     ebx, ebx                        ; kc
    mov     r12, [rsp + EPK_FR_LNS]
    lea     r13, [r12*4]
%%t_fill:
    mov     eax, ebx
    xor     edx, edx
    div     r12d                            ; eax = w, edx = j
    mov     ecx, [rsp + EPK_FR_LF]
    imul    ecx, ecx, 7
    cmp     edx, ecx
    jae     %%t_tail
    mov     ecx, eax
    imul    ecx, [rsp + EPK_FR_LF]          ; w lf
    mov     eax, edx
    xor     edx, edx
    mov     r14d, 7
    div     r14d                            ; eax = j / 7, edx = j % 7
    add     ecx, eax
    jmp     %%t_put
%%t_tail:
    sub     edx, ecx                        ; j - 7 lf
    mov     r14d, edx
    xor     edx, edx
    div     dword [rsp + EPK_FR_LQ]         ; eax = w / lq, edx = w % lq
    imul    edx, [rsp + EPK_FR_LR]
    add     edx, r14d                       ; slot
    mov     ecx, [rsp + EPK_FR_LF]
    lea     ecx, [rcx*4 + rax]              ; set
%%t_put:
    imul    ecx, ecx, 7
    add     ecx, edx
    mov     eax, ebx
    shl     eax, %4
    mov     [rsp + rcx*4], eax
    inc     ebx
    cmp     ebx, r13d
    jb      %%t_fill

    mov     rax, [rsp + EPK_FR_N]
    mov     rbp, [rsp + EPK_FR_E]
    shr     rbp, 1                          ; E / 2
    jz      %%done
    mov     r13, rbp
    imul    r13, rax
    imul    r13, r8                         ; r13 = (E/2) N row bytes: expert m -> m + E/2
    shr     rax, 7
    imul    rbp, rax                        ; (E/2) N/128 (expert pair, nb) pairs
    jz      %%done
    mov     r12, rsi                        ; srcA: expert m, rows 128 nb (linear in the pair index)
    mov     rsi, r8
    shl     rsi, 5                          ; 32 row bytes
    xor     r15d, r15d                      ; block index B
%%b_t:
    mov     r14, rsp
%%b_s:
    mov     eax, r15d
    and     eax, 0x249                      ; o17 ^ o20 ^ o23 ^ o26 of B << 17
    popcnt  eax, eax
    mov     rdx, r12
    lea     r10, [r12 + r13]
    mov     rbx, rdx
    test    eax, 1
    cmovnz  rdx, r10                        ; even granules hold e' & 1 = parity
    cmovnz  r10, rbx
    mov     [rsp + EPK_FR_BE], rdx
    mov     [rsp + EPK_FR_BO], r10
    mov     r11, rdi
    mov     ecx, 4
%%b_r:
    mov     rdx, [rsp + EPK_FR_BE]
    EPK_GRAN %2, 0
    mov     rdx, [rsp + EPK_FR_BO]
    EPK_GRAN %2, 16384
    add     [rsp + EPK_FR_BE], rsi
    add     [rsp + EPK_FR_BO], rsi
    add     r11, 32768
    dec     ecx
    jnz     %%b_r
    add     rdi, 131072
    inc     r15d
    add     r14, 28
    cmp     r14, [rsp + EPK_FR_TEND]
    jb      %%b_s
    lea     r12, [r12 + rsi*4]
    dec     rbp
    jnz     %%b_t
    jmp     %%done
%%cs:
    test    qword [rsp + EPK_FR_N], 511
    jnz     %%done
    mov     rax, r8
    shl     rax, 8                          ; 256 row bytes: h = 0 block -> h = 1 block, and the skip
    mov     [rsp + EPK_FR_SKIP], rax
%%sx:
%if %6 == 0
    ; ---- aid 2, W: blocks in destination order, B = (pair m, nb) K/1024 + set ----
    ; ---- aid 3: pair m = expert e, nb' = 0 .. N/256 - 1 (rows 128 nb, nb = ((nb' >> 1) << 2) | (nb' & 1))
    test    r15, 4095
    jnz     %%done
    mov     rax, [rsp + EPK_FR_N]
    mov     rbp, [rsp + EPK_FR_E]
    shr     rbp, 1                          ; E / 2
    jz      %%done
    mov     r13, rbp
    imul    r13, rax
    imul    r13, r8                         ; (E/2) N row bytes: expert m -> m + E/2
    mov     rcx, [rsp + EPK_FR_SKIP]
    test    rcx, rcx
    cmovnz  r13, rcx                        ; aid 3: row block nb -> nb + 2 (256 rows)
    shr     rax, 7
    imul    rbp, rax                        ; (E/2) N/128 (expert pair, nb) pairs (aid 3: E N/256)
    jz      %%done
    mov     r12, rsi                        ; srcA: expert m, rows 128 nb
    mov     rsi, r8
    shl     rsi, 5                          ; 32 row bytes
    xor     r15d, r15d                      ; block index B
%%x_p:
    xor     ecx, ecx                        ; set column offset: 8 kc of 64 B a set
%%x_s:
    mov     eax, r15d
    and     eax, 0x249                      ; o17 ^ o20 ^ o23 ^ o26 of B << 17
    popcnt  eax, eax
    mov     rdx, r12
    lea     r10, [r12 + r13]
    mov     rbx, rdx
    test    eax, 1
    cmovnz  rdx, r10                        ; even granules hold e' & 1 = parity
    cmovnz  r10, rbx
    add     rdx, rcx
    add     r10, rcx
    mov     [rsp + EPK_FR_BE], rdx
    mov     [rsp + EPK_FR_BO], r10
    mov     r11, rdi
    mov     r14d, 4                         ; granule rows r (n32 4 nb + r) at 32 KiB
%%x_r:
    mov     rdx, [rsp + EPK_FR_BE]
%assign _u 0
%rep 8
    lea     rax, [rdx + _u * 64]
    lea     rbx, [r11 + _u * 2048]
    call    %2
%assign _u _u + 1
%endrep
    mov     rdx, [rsp + EPK_FR_BO]
%assign _u 0
%rep 8
    lea     rax, [rdx + _u * 64]
    lea     rbx, [r11 + 16384 + _u * 2048]
    call    %2
%assign _u _u + 1
%endrep
    add     [rsp + EPK_FR_BE], rsi
    add     [rsp + EPK_FR_BO], rsi
    add     r11, 32768
    dec     r14d
    jnz     %%x_r
    add     rdi, 131072
    inc     r15d
    add     rcx, 512
    cmp     rcx, r8
    jb      %%x_s
    lea     r12, [r12 + rsi*4]
    test    ebp, 1                          ; odd count left = odd nb' done (count starts even)
    jz      %%x_ns
    add     r12, [rsp + EPK_FR_SKIP]        ; aid 3: past the h = 1 rows (aid 2: + 0)
%%x_ns:
    dec     rbp
    jnz     %%x_p
%else
    ; ---- aid 2, WS: per pair m and granule G of the expert's scale stream, both experts' granules ----
    sub     rdi, %5
    test    r15, 4095
    jnz     %%done
    mov     rbp, [rsp + EPK_FR_E]
    shr     rbp, 1
    jz      %%done
    mov     [rsp + EPK_FR_M], rbp
    mov     rax, [rsp + EPK_FR_E]
    imul    rax, [rsp + EPK_FR_N]
    imul    rax, r15
    shr     rax, 1                          ; W region bytes E N K / 2
    add     rax, 0x1FFFFF
    shr     rax, 21
    shl     rax, 4                          ; WSR / 128 KiB
    mov     [rsp + EPK_FR_B0], rax
    mov     rax, [rsp + EPK_FR_N]
    imul    rax, r15
    shr     rax, 19                         ; N K / 32 / 16 KiB granules an expert
    jz      %%done
    mov     [rsp + EPK_FR_GPE], rax
    mov     rax, r8
    imul    rax, [rsp + EPK_FR_N]
    imul    rax, rbp                        ; (E/2) N KS
    mov     [rsp + EPK_FR_OFFB], rax
    mov     rax, [rsp + EPK_FR_SKIP]
    test    rax, rax
    jz      %%y_m0
    ; aid 3: E pairs (m = e), half = virtual expert of N/2 rows (GPE / 2 granules), other half 256 rows on
    mov     [rsp + EPK_FR_OFFB], rax
    shl     qword [rsp + EPK_FR_M], 1
    shr     qword [rsp + EPK_FR_GPE], 1
%%y_m0:
    mov     r12, rsi                        ; expert m at (R 0, kc 0)
%%y_m:
    mov     qword [rsp + EPK_FR_RG], 0
    mov     r13, r12
    add     r13, [rsp + EPK_FR_OFFB]        ; expert m + E/2
    mov     r14, r15
    shr     r14, 7                          ; kc left in the row group
    xor     esi, esi                        ; G
%%y_g:
    mov     rax, rsi
    shr     rax, 2
    add     rax, [rsp + EPK_FR_B0]          ; block index B
    mov     edx, eax
    and     edx, 0x249
    popcnt  edx, edx
    shl     rax, 17
    add     rax, rdi
    mov     ecx, esi
    and     ecx, 3
    shl     ecx, 15
    add     rax, rcx                        ; granule G % 4, o14 = 0
    lea     rcx, [rax + 16384]
    mov     r11, rax
    test    edx, 1
    cmovnz  r11, rcx                        ; expert m (e' & 1 = 0): o14 = parity
    cmovnz  rcx, rax
    mov     rdx, rcx                        ; expert m + E/2: the other half
    mov     ebp, 128                        ; 128-B pieces a granule
%%y_p:
    mov     rax, r12
    mov     rbx, r11
    call    %2
    mov     rax, r13
    mov     rbx, rdx
    call    %2
    add     r11, 128
    add     rdx, 128
    add     r12, 4
    add     r13, 4
    dec     r14
    jnz     %%y_n
    mov     r14, r15
    shr     r14, 7
    lea     r12, [r12 + r9*2]               ; next row group: + 32 KS - KS
    sub     r12, r8
    lea     r13, [r13 + r9*2]
    sub     r13, r8
    inc     qword [rsp + EPK_FR_RG]
    test    qword [rsp + EPK_FR_RG], 7
    jnz     %%y_n
    add     r12, [rsp + EPK_FR_SKIP]        ; aid 3: 8 row groups (2 row blocks) done: past the h = 1 rows
    add     r13, [rsp + EPK_FR_SKIP]
%%y_n:
    dec     ebp
    jnz     %%y_p
    inc     rsi
    cmp     rsi, [rsp + EPK_FR_GPE]
    jb      %%y_g
    mov     rax, [rsp + EPK_FR_GPE]
    shr     rax, 2
    add     [rsp + EPK_FR_B0], rax
    dec     qword [rsp + EPK_FR_M]
    jnz     %%y_m
%endif
%%done:
    sfence
    vzeroupper
    add     rsp, EPK_FRAME
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret
%endmacro

EPK_PACK ergo_pack_w, _epk_w_unit, 1, 6, 0, 0
EPK_PACK ergo_pack_s, _epk_s_unit, 5, 2, 2048, 1

; --- ergo_pack_size(rdi = N, rsi = K, edx = aid) -> rax; _e: rcx = E ---
ergo_pack_size:
    mov     ecx, 64
ergo_pack_size_e:
    mov     r8, rcx                         ; E
    cmp     edx, 3
    je      .sx                             ; aid 3: same size as aid 2
    cmp     edx, 2
    je      .sx
    test    edx, edx
    jnz     .aid
    mov     rax, rdi
    shr     rax, 5
    imul    rax, r8
    mov     rcx, rsi
    shr     rcx, 7
    imul    rax, rcx
    imul    rax, rax, EPK_UNIT
    ret
.aid:
    mov     rax, rsi
    shr     rax, 9
    call    _epk_geom                       ; eax = nsets
    inc     r8
    shr     r8, 1                           ; ceil(E / 2)
    imul    rax, r8
    shr     rdi, 7
    imul    rax, rdi
    shl     rax, 17
    ret
.sx:                                        ; roundup(E N K/2, 2 MiB) + E N K/32
    mov     rax, rdi
    imul    rax, rsi
    imul    rax, r8
    mov     rcx, rax
    shr     rax, 1
    add     rax, 0x1FFFFF
    and     rax, -0x200000
    shr     rcx, 5
    add     rax, rcx
    ret

align 64
_epk_iota:
    dd      0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
