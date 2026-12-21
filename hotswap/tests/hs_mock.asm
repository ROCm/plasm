; ============================================================================
; hotswap/tests/hs_mock.asm - CPU-only test fixture for hotswap/hotswap_core.asm
;
; Linked with the core into a shared object and driven from Python (ctypes) by
; test_hotswap_core.py. Provides:
;   * one mock backend descriptor per GPU target, with and without the
;     "RSRC3 from the image" capability
;   * backend operations that log every call together with the value of
;     HSX_ACTIVE at that moment (to prove what is published when), return a
;     status the test can set, and record the arguments of the last dispatch
;   * hs_layout: the offsets and sizes of hotswap.inc / kbundle.inc, so the test
;     reads the layout from the assembled includes instead of repeating it
; The backend context (rdi of every operation) is the hot-swap context itself.
; ============================================================================

bits 64
default rel

%include "hotswap.inc"

%define MOCK_LOG_CAP    4096
%define MOCK_OP_FLUSH   1
%define MOCK_OP_DRAIN   2
%define MOCK_OP_INVAL   3
%define MOCK_OP_ICACHE  4
%define MOCK_OP_REBIND  5
%define MOCK_OP_ENQUEUE 6
%define MOCK_OP_SYNC    7
%define MOCK_OP_PROTECT 8

section .bss
global hs_mock_log, hs_mock_log_len, hs_mock_ret, hs_mock_last, hs_mock_corrupt, hs_mock_misaligned
hs_mock_log:        resq MOCK_LOG_CAP * 2   ; { op, HSX_ACTIVE at the time of the call }
hs_mock_log_len:    resq 1
hs_mock_ret:        resq 16                 ; status returned by operation n (0 = ok)
hs_mock_last:       resq 8                  ; last dispatch: entry, kernarg, grid_x, lds, barrier; rebind old, new; protect va
hs_mock_corrupt:    resq 1                  ; if set: flush_writes flips the low bit of this byte once
hs_mock_misaligned: resq 1                  ; bit n: operation n was called with a stack that is not 16-byte aligned

section .text

; mock_log(eax = op, rdi = ctx): append to the call log. Clobbers rcx, rdx.
; Every operation calls it first, so rsp is 16-byte aligned here exactly when the core
; called the operation the way the SysV convention asks for.
mock_log:
    test rsp,15
    jz .aligned
    bts qword [hs_mock_misaligned],rax
.aligned:
    mov rcx,[hs_mock_log_len]
    cmp rcx,MOCK_LOG_CAP
    jae .full
    lea rdx,[hs_mock_log]
    shl rcx,4
    mov [rdx+rcx],rax
    mov rax,[rdi+HSX_ACTIVE]
    mov [rdx+rcx+8],rax
    inc qword [hs_mock_log_len]
.full:
    ret

%macro MOCK_STATUS_OP 2                     ; label, op id
%1:
    mov eax,%2
    call mock_log
    lea rdx,[hs_mock_ret]
    mov rax,[rdx+%2*8]
    ret
%endmacro

mock_flush:
    mov eax,MOCK_OP_FLUSH
    call mock_log
    mov rax,[hs_mock_corrupt]
    test rax,rax
    jz .r
    xor byte [rax],1
    mov qword [hs_mock_corrupt],0
.r:
    xor eax,eax
    ret

MOCK_STATUS_OP mock_drain,  MOCK_OP_DRAIN
MOCK_STATUS_OP mock_inval,  MOCK_OP_INVAL
MOCK_STATUS_OP mock_icache, MOCK_OP_ICACHE
MOCK_STATUS_OP mock_sync,   MOCK_OP_SYNC

mock_rebind:
    lea r8,[hs_mock_last]
    mov [r8+40],rsi
    mov [r8+48],rdx
    mov eax,MOCK_OP_REBIND
    call mock_log
    lea rdx,[hs_mock_ret]
    mov rax,[rdx+MOCK_OP_REBIND*8]
    ret

mock_enqueue:
    lea r10,[hs_mock_last]
    mov [r10+0],rsi
    mov [r10+8],rdx
    mov ecx,ecx
    mov [r10+16],rcx
    mov r8d,r8d
    mov [r10+24],r8
    movsxd r9,r9d
    mov [r10+32],r9
    mov eax,MOCK_OP_ENQUEUE
    call mock_log
    lea rdx,[hs_mock_ret]
    mov rax,[rdx+MOCK_OP_ENQUEUE*8]
    ret

mock_protect:
    lea r8,[hs_mock_last]
    mov [r8+56],rsi
    mov eax,MOCK_OP_PROTECT
    call mock_log
    lea rdx,[hs_mock_ret]
    mov rax,[rdx+MOCK_OP_PROTECT*8]
    ret

; MOCK_BACKEND label, caps, target id, with_rebind_and_protect
%macro MOCK_BACKEND 4
align 16, db 0
global %1
%1:
    dd 0x7E570000 + (%3)
    dd (%2)
    dd (%3)
    dd 0
    HSB_OP %1, mock_flush
    HSB_OP %1, mock_drain
    HSB_OP %1, mock_inval
    HSB_OP %1, mock_icache
%if %4
    HSB_OP %1, mock_rebind
%else
    dq 0
%endif
    HSB_OP %1, mock_enqueue
    HSB_OP %1, mock_sync
%if %4
    HSB_OP %1, mock_protect
%else
    dq 0
%endif
%endmacro

%assign t 1
%rep KB_TGT_COUNT
    MOCK_BACKEND hs_mock_backend_ %+ t, HSB_CAP_RSRC3 | HSB_CAP_HDP, t, 0
    MOCK_BACKEND hs_mock_backend_legacy_ %+ t, HSB_CAP_HDP, t, 0
%assign t t+1
%endrep
    MOCK_BACKEND hs_mock_backend_full, HSB_CAP_RSRC3 | HSB_CAP_HDP | HSB_CAP_CODE_RO, KB_TGT_GFX1201, 1

; Layout of the includes, as { name, value } pairs; read by the Python tests.
%macro LAYOUT 2
    dq %%name, %2
[section .rodata]
%%name: db %1, 0
__SECT__
%endmacro

section .data
global hs_layout
hs_layout:
    LAYOUT 'HS_SLOT_CAP', HS_SLOT_CAP
    LAYOUT 'HS_CELL_CAP', HS_CELL_CAP
    LAYOUT 'HSX_BYTES', HSX_BYTES
    LAYOUT 'HSX_ACTIVE', HSX_ACTIVE
    LAYOUT 'HSX_STATE', HSX_STATE
    LAYOUT 'HSX_NSLOTS', HSX_NSLOTS
    LAYOUT 'HSX_EPOCH_SEQ', HSX_EPOCH_SEQ
    LAYOUT 'HSX_GOLD_USED', HSX_GOLD_USED
    LAYOUT 'HSX_NCELLS', HSX_NCELLS
    LAYOUT 'HSX_NEXT_CELL', HSX_NEXT_CELL
    LAYOUT 'HSX_SPARE', HSX_SPARE
    LAYOUT 'HSX_STAT_STAGES', HSX_STAT_STAGES
    LAYOUT 'HSX_STAT_COMMITS', HSX_STAT_COMMITS
    LAYOUT 'HSX_STAT_ROLLBACKS', HSX_STAT_ROLLBACKS
    LAYOUT 'HSX_STAT_REJECTS', HSX_STAT_REJECTS
    LAYOUT 'HSX_LAST_STAGE_TSC', HSX_LAST_STAGE_TSC
    LAYOUT 'HSX_LAST_SWAP_TSC', HSX_LAST_SWAP_TSC
    LAYOUT 'HSX_REG', HSX_REG
    LAYOUT 'HSX_CELLS', HSX_CELLS
    LAYOUT 'HSX_TBL_GOLDEN', HSX_TBL_GOLDEN
    LAYOUT 'HSX_TBL_A', HSX_TBL_A
    LAYOUT 'HSX_TBL_B', HSX_TBL_B
    LAYOUT 'HST_EPOCH', HST_EPOCH
    LAYOUT 'HST_NSLOTS', HST_NSLOTS
    LAYOUT 'HST_FLAGS', HST_FLAGS
    LAYOUT 'HST_ENTRIES', HST_ENTRIES
    LAYOUT 'HST_BYTES', HST_BYTES
    LAYOUT 'HSE_BUNDLE_VA', HSE_BUNDLE_VA
    LAYOUT 'HSE_GENERATION', HSE_GENERATION
    LAYOUT 'HSE_RSRC1', HSE_RSRC1
    LAYOUT 'HSE_RSRC2', HSE_RSRC2
    LAYOUT 'HSE_RSRC3', HSE_RSRC3
    LAYOUT 'HSE_LDS_BYTES', HSE_LDS_BYTES
    LAYOUT 'HSE_WG_SIZE', HSE_WG_SIZE
    LAYOUT 'HSE_GRID_MUL', HSE_GRID_MUL
    LAYOUT 'HSE_GRID_SHR', HSE_GRID_SHR
    LAYOUT 'HSE_BARRIER', HSE_BARRIER
    LAYOUT 'HSE_WAVE', HSE_WAVE
    LAYOUT 'HSE_FLAGS', HSE_FLAGS
    LAYOUT 'HSE_KERNARG_BYTES', HSE_KERNARG_BYTES
    LAYOUT 'HSE_CRC', HSE_CRC
    LAYOUT 'HSE_CELL', HSE_CELL
    LAYOUT 'HSE_BYTES', HSE_BYTES
    LAYOUT 'HSR_GOLDEN_VA', HSR_GOLDEN_VA
    LAYOUT 'HSR_CONTRACT', HSR_CONTRACT
    LAYOUT 'HSR_ACTIVE_CELL', HSR_ACTIVE_CELL
    LAYOUT 'HSR_COMMITS', HSR_COMMITS
    LAYOUT 'HSR_ROLLBACKS', HSR_ROLLBACKS
    LAYOUT 'HSR_STAGES', HSR_STAGES
    LAYOUT 'HSR_REJECTS', HSR_REJECTS
    LAYOUT 'HSR_BYTES', HSR_BYTES
    LAYOUT 'HSC_STATE', HSC_STATE
    LAYOUT 'HSC_SLOT', HSC_SLOT
    LAYOUT 'HSC_ENTRY', HSC_ENTRY
    LAYOUT 'HSC_BYTES', HSC_BYTES
    LAYOUT 'HSI_BYTES', HSI_BYTES
    LAYOUT 'HSB_BYTES', HSB_BYTES
    LAYOUT 'KB_F_GOLDEN', KB_F_GOLDEN
    LAYOUT 'KB_F_CANDIDATE', KB_F_CANDIDATE
    LAYOUT 'HSB_FLUSH_WRITES', HSB_FLUSH_WRITES
    LAYOUT 'HSB_DRAIN', HSB_DRAIN
    LAYOUT 'HSB_INVALIDATE', HSB_INVALIDATE
    LAYOUT 'HSB_FLUSH_ICACHE', HSB_FLUSH_ICACHE
    LAYOUT 'HSB_REBIND', HSB_REBIND
    LAYOUT 'HSB_ENQUEUE', HSB_ENQUEUE
    LAYOUT 'HSB_SYNC', HSB_SYNC
    LAYOUT 'HSB_PROTECT', HSB_PROTECT
    LAYOUT 'KB_HDR_OFF', KB_HDR_OFF
    LAYOUT 'KB_HDR_BYTES', KB_HDR_BYTES
    LAYOUT 'KB_CODE_OFF', KB_CODE_OFF
    LAYOUT 'KB_MAGIC', KB_MAGIC
    LAYOUT 'KB_MAGIC_OFF', KB_MAGIC_OFF
    LAYOUT 'KB_ABI', KB_ABI
    LAYOUT 'KB_HDR_SIZE', KB_HDR_SIZE
    LAYOUT 'KB_TARGET', KB_TARGET
    LAYOUT 'KB_WAVE', KB_WAVE
    LAYOUT 'KB_QUEUE', KB_QUEUE
    LAYOUT 'KB_FLAGS', KB_FLAGS
    LAYOUT 'KB_GENERATION', KB_GENERATION
    LAYOUT 'KB_SLOT', KB_SLOT
    LAYOUT 'KB_CONTRACT', KB_CONTRACT
    LAYOUT 'KB_BUNDLE_BYTES', KB_BUNDLE_BYTES
    LAYOUT 'KB_CODE_BYTES', KB_CODE_BYTES
    LAYOUT 'KB_RSRC1', KB_RSRC1
    LAYOUT 'KB_RSRC2', KB_RSRC2
    LAYOUT 'KB_RSRC3', KB_RSRC3
    LAYOUT 'KB_KCP', KB_KCP
    LAYOUT 'KB_RSRC3_KIND', KB_RSRC3_KIND
    LAYOUT 'KB_BARRIER', KB_BARRIER
    LAYOUT 'KB_VGPRS', KB_VGPRS
    LAYOUT 'KB_SGPRS', KB_SGPRS
    LAYOUT 'KB_AGPRS', KB_AGPRS
    LAYOUT 'KB_USER_SGPRS', KB_USER_SGPRS
    LAYOUT 'KB_LDS_BYTES', KB_LDS_BYTES
    LAYOUT 'KB_LDS_DYN_MAX', KB_LDS_DYN_MAX
    LAYOUT 'KB_SCRATCH_BYTES', KB_SCRATCH_BYTES
    LAYOUT 'KB_KERNARG_BYTES', KB_KERNARG_BYTES
    LAYOUT 'KB_WG_SIZE', KB_WG_SIZE
    LAYOUT 'KB_GRID_MUL', KB_GRID_MUL
    LAYOUT 'KB_GRID_SHR', KB_GRID_SHR
    LAYOUT 'KB_GUARD', KB_GUARD
    LAYOUT 'KB_ISA_HASH', KB_ISA_HASH
    LAYOUT 'KB_VERIFIER_HASH', KB_VERIFIER_HASH
    LAYOUT 'KB_SOURCE_HASH', KB_SOURCE_HASH
    LAYOUT 'KB_NAME', KB_NAME
    LAYOUT 'KB_RSVD', KB_RSVD
    LAYOUT 'KB_CRC', KB_CRC
    LAYOUT 'KB_GUARD_BYTES', KB_GUARD_BYTES
    LAYOUT 'KB_VERIFIER_HASH_V1', KB_VERIFIER_HASH_V1
    LAYOUT 'KB_TGT_COUNT', KB_TGT_COUNT
    LAYOUT 'KBT_BYTES', KBT_BYTES
    LAYOUT 'HS_E_ARG', HS_E_ARG
    LAYOUT 'HS_E_STATE', HS_E_STATE
    LAYOUT 'HS_E_SLOT', HS_E_SLOT
    LAYOUT 'HS_E_NOSPACE', HS_E_NOSPACE
    LAYOUT 'HS_E_TOOBIG', HS_E_TOOBIG
    LAYOUT 'HS_E_SIZE', HS_E_SIZE
    LAYOUT 'HS_E_MAGIC', HS_E_MAGIC
    LAYOUT 'HS_E_ABI', HS_E_ABI
    LAYOUT 'HS_E_TARGET', HS_E_TARGET
    LAYOUT 'HS_E_FLAGS', HS_E_FLAGS
    LAYOUT 'HS_E_UNVERIFIED', HS_E_UNVERIFIED
    LAYOUT 'HS_E_GENERATION', HS_E_GENERATION
    LAYOUT 'HS_E_DESC', HS_E_DESC
    LAYOUT 'HS_E_RSRC3', HS_E_RSRC3
    LAYOUT 'HS_E_REGS', HS_E_REGS
    LAYOUT 'HS_E_LDS', HS_E_LDS
    LAYOUT 'HS_E_LAUNCH', HS_E_LAUNCH
    LAYOUT 'HS_E_CRC', HS_E_CRC
    LAYOUT 'HS_E_CONTRACT', HS_E_CONTRACT
    LAYOUT 'HS_E_PINNED', HS_E_PINNED
    LAYOUT 'HS_E_READBACK', HS_E_READBACK
    LAYOUT 'HS_E_BADIMAGE', HS_E_BADIMAGE
    LAYOUT 'HS_E_DRAIN', HS_E_DRAIN
    LAYOUT 'HS_E_ICACHE', HS_E_ICACHE
    LAYOUT 'HS_E_REBIND', HS_E_REBIND
    LAYOUT 'HS_E_EMPTY', HS_E_EMPTY
    LAYOUT 'HS_E_BUSY', HS_E_BUSY
    LAYOUT 'HS_E_BACKEND', HS_E_BACKEND
    dq 0, 0
