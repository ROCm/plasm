; ============================================================================
; arch/gfx1250/runtime/kfd_mgpu.asm - Pure x86-64 NASM 8-GPU /dev/kfd 3-XCC AQL
;
; Zero-libc, zero-ROCm, zero-RCCL multi-GPU driver for up to 8x gfx1250
; (gfx1250, SPX 4-GPU or DPX 8-GPU TP8/EP8).
; Uses KFD_QUEUE_TYPE_COMPUTE_AQL (= 2) so every kernel dispatches across ALL
; 3 XCCs (96 CUs/GPU) instead of 1-XCC PM4!
;
; Dynamically parses KFD sysfs topology properties per GPU (drm_render_minor,
; cwsr_size, ctl_stack_size, num_xcc, simd_count, simd_per_cu) to satisfy exact
; amdgpu 7.2.4 kfd_queue_acquire_buffers BO sizing across SPX/DPX/QPX modes.
;
; Exports (exact ABI preserved):
; kfd_mgpu_init(edi = n_gpus [1..8]) -> rax (0 ok, <0 stage error)
; kfd_mgpu_alloc_vram(edi = gpu, rsi = size, edx = flags) -> rax = va
; kfd_mgpu_alloc_vram_p2p(edi = owner_gpu, rsi = size) -> rax = va (HBM4 mapped to ALL GPUs via XGMI P2P)
; kfd_mgpu_alloc_shared(rdi = size) -> rax = va (coherent exec GTT mapped to ALL GPUs, +4 KiB guard pad)
; kfd_mgpu_enqueue(edi = gpu, rsi = desc_va, rdx = kernarg_va,
; ecx = grid_x, r8d = block_x, r9d = lds_bytes)
; kfd_mgpu_enqueue_sys(edi = gpu, rsi = desc_va, rdx = kernarg_va,
; ecx = grid_x, r8d = block_x, r9d = lds_bytes)
; kfd_mgpu_enqueue_nobar(edi = gpu, rsi = desc_va, rdx = kernarg_va,
; ecx = grid_x, r8d = block_x, r9d = lds_bytes)
; kfd_mgpu_enqueue_csbar(edi = gpu, rsi = desc_va, rdx = kernarg_va,
; ecx = grid_x, r8d = block_x, r9d = lds_bytes)
; kfd_mgpu_set_csbar_mode(edi = enable) -> void
; kfd_mgpu_kick_all -> void
; kfd_mgpu_sync_all -> rax (0 ok, -1 timeout)
; kfd_mgpu_ib_alloc(edi = gpu, rsi = bytes) -> rax = va (GTT coherent AQL packet buffer)
; kfd_mgpu_ib_begin(edi = gpu, rsi = ib_va, edx = max_bytes) -> void
; kfd_mgpu_ib_end(edi = gpu) -> eax = ib_dw_count
; kfd_mgpu_enqueue_ib(edi = gpu, rsi = ib_va, edx = ib_dw_count) -> void
; kfd_mgpu_fini -> void
;
; Per-dispatch profiler backend (opt-in, PLASM_KPROF=1|2, see
; tools/prof/plasm_prof.inc): sets ENABLE_PROFILING in each amd_queue_t,
; attaches an amd_signal_t ring per GPU to the portable core and gives every
; profiled AQL packet its own completion signal, whose start_ts/end_ts the CP
; fills in. Off: no allocation, no queue property, one branch per enqueue.
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "plasm_prof.inc"

%define MGPU_MAX_GPUS           8
%define MGPU_AQL_RING_PKTS      4096                    ; 4096 x 64B = 256 KiB (covers full 62-layer step)
%define MGPU_AQL_RING_SIZE      (MGPU_AQL_RING_PKTS * 64) ; 0x40000 (256 KiB)
%define MGPU_AQL_RING_ALLOC     (MGPU_AQL_RING_SIZE * 2)  ; 0x80000 (512 KiB, KFD_MEM_AQL_QUEUE 2x wrap)
%define MGPU_AQL_RING_MASK      (MGPU_AQL_RING_PKTS - 1)
%define MGPU_EOP_SIZE           4096                    ; 4 KiB EOP (exact BO == arg match)
%define MGPU_CWSR_DEF_SZ        29388800                ; gfx1250 DPX default per-XCC CWSR
%define MGPU_CTL_DEF_SZ         28672                   ; gfx1250 DPX default ctl_stack_size

; HSA 1.1 AQL packet header constants:
; bits [7:0] = type (1=INVALID, 2=KERNEL_DISPATCH, 3=BARRIER_AND)
; bit [8] = barrier (1)
; bits [10:9] = scacquire_fence_scope (0=NONE, 1=AGENT, 2=SYSTEM)
; bits [12:11] = screlease_fence_scope (0=NONE, 1=AGENT, 2=SYSTEM)
%define AQL_HDR_INVALID         0x0001
%define AQL_HDR_DISP_AGENT      0x0B02                  ; type=2 | bar=1 | acq=AGENT(1) | rel=AGENT(1)
%define AQL_HDR_DISP_SYS        0x1502                  ; type=2 | bar=1 | acq=SYSTEM(2) | rel=SYSTEM(2)
%define AQL_HDR_DISP_NOBAR      0x0802                  ; type=2 | bar=0 | acq=NONE(0) | rel=AGENT(1)
%define AQL_HDR_DISP_AGENT_NOREL 0x0302                 ; type=2 | bar=1 | acq=AGENT(1) | rel=NONE(0)
%define AQL_HDR_DISP_NOBAR_NOREL 0x0002                 ; type=2 | bar=0 | acq=NONE(0) | rel=NONE(0)
%define AQL_HDR_DISP_CSBAR      0x0B02                  ; type=2 | bar=1 | acq=AGENT(1) | rel=AGENT(1)
%define AQL_HDR_BARRIER_AND_SYS 0x1503                  ; type=3 | bar=1 | acq=SYSTEM(2) | rel=SYSTEM(2)

; amd_queue_t byte offsets (stored at va_ptrs)
%define AMD_Q_TYPE              0x00                    ; u32 = 0 (HSA_QUEUE_TYPE_MULTI)
%define AMD_Q_FEATURES          0x04                    ; u32 = 1 (KERNEL_DISPATCH)
%define AMD_Q_BASE_ADDR         0x08                    ; u64 = va_ring
%define AMD_Q_DOORBELL_SIG      0x10                    ; u64 = doorbell_ptr
%define AMD_Q_SIZE              0x18                    ; u32 = MGPU_AQL_RING_PKTS
%define AMD_Q_ID                0x20                    ; u64 = queue_id
%define AMD_Q_WRITE_DISP_ID     0x38                    ; u64 = write_dispatch_id
%define AMD_Q_MAX_CU_ID         0x48                    ; u32 = num_cus - 1
%define AMD_Q_MAX_WAVE_ID       0x4C                    ; u32 = 15
%define AMD_Q_READ_DISP_ID      0x80                    ; u64 = read_dispatch_id
%define AMD_Q_READ_DISP_OFF     0x88                    ; u32 = 0x80
%define AMD_Q_PROPERTIES        0xB4                    ; u32 queue_properties
%define AMD_QP_ENABLE_PROFILING 0x8                     ; bit 3: CP writes signal start_ts/end_ts

; amd_signal_t byte offsets (stored at va_sig)
%define AMD_SIG_KIND            0x00                    ; i64 = 1 (AMD_SIGNAL_KIND_USER)
%define AMD_SIG_VALUE           0x08                    ; i64 = 1 -> 0 on completion
%define AMD_SIG_START_TS        0x20                    ; u64 dispatch start (profiling queues)
%define AMD_SIG_END_TS          0x28                    ; u64 dispatch end
%define AMDKFD_IOC_GET_CLOCK_COUNTERS 0xc0284b05        ; _IOWR('K', 0x05, 40 B)

; Per-GPU state record (256 bytes per GPU)
struc GpuCtx
    .gpu_id:        resd 1      ; +0x00
    .fd_drm:        resd 1      ; +0x04
    .queue_id:      resd 1      ; +0x08
    .queued_disps:  resd 1      ; +0x0C
    .va_ring:       resq 1      ; +0x10
    .va_eop:        resq 1      ; +0x18
    .va_ptrs:       resq 1      ; +0x20 (amd_queue_t page)
    .va_sig:        resq 1      ; +0x28 (amd_signal_t page)
    .va_cwsr:       resq 1      ; +0x30
    .va_cursor:     resq 1      ; +0x38 (per-GPU VRAM bump allocator)
    .doorbell_ptr:  resq 1      ; +0x40
    .wptr_val:      resq 1      ; +0x48 (monotonic 64-bit AQL packet index)
    .last_kick_wptr: resq 1     ; +0x50 (last kicked wptr_val, skips redundant BAR2 kicks)
    .last_desc_va:  resq 1      ; +0x58
    .last_lds:      resd 1      ; +0x60
    .last_block_x:  resd 1      ; +0x64
    .h_ring:        resq 1      ; +0x68
    .h_eop:         resq 1      ; +0x70
    .h_ptrs:        resq 1      ; +0x78
    .h_sig:         resq 1      ; +0x80
    .h_cwsr:        resq 1      ; +0x88
    .ib_va:         resq 1      ; +0x90 (active IB recording base VA)
    .ib_max_dw:     resd 1      ; +0x98 (max IB capacity in dwords; 16 dws = 1 AQL pkt)
    .ib_dw_count:   resd 1      ; +0x9C (recorded dwords in IB = n_pkts * 16)
    .ib_rec_mode:   resd 1      ; +0xA0 (1 = redirect enqueue* into IB, 0 = live ring)
    ._pad:          resb (256 - 0xA4)
endstruc

section .rodata
p_kfd_m:            db '/dev/kfd',0
p_m_render_pfx:     db '/dev/dri/renderD',0
k_m_cwsr_sz:        db 'cwsr_size ',0
k_m_ctl_sz:         db 'ctl_stack_size ',0
k_m_num_xcc:        db 'num_xcc ',0
k_m_drm_minor:      db 'drm_render_minor ',0
k_m_simd_cnt:       db 'simd_count ',0
k_m_simd_per_cu:    db 'simd_per_cu ',0
; gfx1250 topology: KFD nodes 2..9 (renderD minor parsed dynamically from properties)
p_gpu_id_tbl:       dq p_gid0, p_gid1, p_gid2, p_gid3, p_gid4, p_gid5, p_gid6, p_gid7
p_props_tbl:        dq p_prp0, p_prp1, p_prp2, p_prp3, p_prp4, p_prp5, p_prp6, p_prp7
p_gid0:             db '/sys/class/kfd/kfd/topology/nodes/2/gpu_id',0
p_gid1:             db '/sys/class/kfd/kfd/topology/nodes/3/gpu_id',0
p_gid2:             db '/sys/class/kfd/kfd/topology/nodes/4/gpu_id',0
p_gid3:             db '/sys/class/kfd/kfd/topology/nodes/5/gpu_id',0
p_gid4:             db '/sys/class/kfd/kfd/topology/nodes/6/gpu_id',0
p_gid5:             db '/sys/class/kfd/kfd/topology/nodes/7/gpu_id',0
p_gid6:             db '/sys/class/kfd/kfd/topology/nodes/8/gpu_id',0
p_gid7:             db '/sys/class/kfd/kfd/topology/nodes/9/gpu_id',0
p_prp0:             db '/sys/class/kfd/kfd/topology/nodes/2/properties',0
p_prp1:             db '/sys/class/kfd/kfd/topology/nodes/3/properties',0
p_prp2:             db '/sys/class/kfd/kfd/topology/nodes/4/properties',0
p_prp3:             db '/sys/class/kfd/kfd/topology/nodes/5/properties',0
p_prp4:             db '/sys/class/kfd/kfd/topology/nodes/6/properties',0
p_prp5:             db '/sys/class/kfd/kfd/topology/nodes/7/properties',0
p_prp6:             db '/sys/class/kfd/kfd/topology/nodes/8/properties',0
p_prp7:             db '/sys/class/kfd/kfd/topology/nodes/9/properties',0

section .bss
alignb 64
g_fd_kfd:           resd 1
g_n_gpus:           resd 1
g_csbar_default:    resd 1
g_shared_cursor:    resq 1              ; Shared coherent GTT VA cursor (0x0000_0040_0000_0000+)
g_all_gpu_ids:      resd MGPU_MAX_GPUS
alignb 64
g_gpus:             resb (MGPU_MAX_GPUS * GpuCtx_size)
alignb 16
m_cwsr_sz:          resd 1
m_ctl_sz:           resd 1
m_num_xcc:          resd 1
m_drm_minor:        resd 1
m_simd_cnt:         resd 1
m_simd_pcu:         resd 1
m_max_cu_id:        resd 1
m_cwsr_alloc_sz:    resq 1
alignb 16
m_sysfs_buf:        resb 2048
m_render_path:      resb 32
m_ioc_buf:          resb 128
alignb 64
g_desc_cache:       resq (1024 * 2)     ; Host cache: {desc_va, (priv<<32)|group} to avoid VRAM MMIO reads
kp_want:            resd 1              ; prof_init said profiling is requested
kp_qprop:           resd 1              ; set ENABLE_PROFILING in amd_queue_t (default 1)
kp_sig_bases:       resq MGPU_MAX_GPUS  ; per-GPU VRAM signal rings (default)
alignb 8
kp_clk_args:        resq 5              ; kfd_ioctl_get_clock_counters_args

section .data
align 8
kp_backend:                             ; ProfBackend (plasm_prof.inc)
    dq kp_backend_name                  ; .name
    dq 0                                ; .sig_base (set in kp_setup)
    dd 64, AMD_SIG_VALUE, AMD_SIG_START_TS, AMD_SIG_END_TS
    dq kp_clock                         ; .clock_fn
    dd 0, 0                             ; .n_queues, .ticks_hz (0 = fitted by the tool)
    dq 0                                ; .sig_bases (VRAM rings: kp_sig_bases)
kp_backend_name:    db 'gfx1250-kfd-aql',0
kp_env_sig:         db 'PLASM_KPROF_SIG=',0
kp_env_qprop:       db 'PLASM_KPROF_QPROP=',0
kp_n_ib_copy:       db 'ib_copy',0
kp_n_kick:          db 'doorbell',0
kp_n_wait:          db 'sync_wait',0

section .text
global kfd_mgpu_init
global kfd_mgpu_alloc_vram
global kfd_mgpu_alloc_vram_p2p
global kfd_mgpu_alloc_shared
global kfd_mgpu_enqueue
global kfd_mgpu_enqueue_sys
global kfd_mgpu_enqueue_nobar
global kfd_mgpu_enqueue_norel
global kfd_mgpu_enqueue_nobar_norel
global kfd_mgpu_enqueue_csbar
global kfd_mgpu_set_csbar_mode
global kfd_mgpu_kick_all
global kfd_mgpu_sync_all
global kfd_mgpu_now_ns
global kfd_mgpu_sync_all_ts
global kfd_mgpu_ib_alloc
global kfd_mgpu_ib_begin
global kfd_mgpu_ib_end
global kfd_mgpu_enqueue_ib
global kfd_mgpu_enqueue_ib_all_split
global kfd_mgpu_fini
global kp_clock
%ifdef CB_WTRACE
global wtrace_asm_prof_host_begin
global wtrace_asm_prof_host_end
global wtrace_asm_prof_host_mark
global wtrace_asm_register_kernel
global wtrace_asm_register_ka_range
global wtrace_asm_step_boundary
extern g_wtrace_on
extern wtrace_init
extern wtrace_on_enqueue
extern wtrace_host_begin
extern wtrace_host_end
extern wtrace_host_mark
extern wtrace_register_kernel
extern wtrace_register_ka_range
extern wtrace_step_boundary
extern wtrace_fini
extern wtrace_fault_hold
%endif

m_parse_u32:
    xor eax,eax
.lp:
    movzx ecx,byte [rdi]
    sub ecx,'0'
    cmp ecx,9
    ja .done
    imul eax,eax,10
    add eax,ecx
    inc rdi
    jmp .lp
.done:
    ret

m_parse_prop_u32:
    push rbx
.line:
    mov al,[rdi]
    test al,al
    jz .not_found
    mov rbx,rdi
    mov rcx,rsi
.cmp:
    mov dl,[rcx]
    test dl,dl
    jz .matched
    cmp [rbx],dl
    jne .next_line
    inc rbx
    inc rcx
    jmp .cmp
.matched:
    mov rdi,rbx
    call m_parse_u32
    pop rbx
    ret
.next_line:
    mov al,[rdi]
    test al,al
    jz .not_found
    inc rdi
    cmp al,10
    jne .next_line
    jmp .line
.not_found:
    xor eax,eax
    pop rbx
    ret

m_fmt_render_path:
    push rbx
    lea rcx,[p_m_render_pfx]
.cpy:
    mov al,[rcx]
    test al,al
    jz .digits
    mov [rdi],al
    inc rdi
    inc rcx
    jmp .cpy
.digits:
    mov eax,esi
    xor ecx,ecx
    mov ebx,10
.div_lp:
    xor edx,edx
    div ebx
    add dl,'0'
    push rdx
    inc ecx
    test eax,eax
    jnz .div_lp
.pop_lp:
    pop rdx
    mov [rdi],dl
    inc rdi
    dec ecx
    jnz .pop_lp
    mov byte [rdi],0
    pop rbx
    ret

; Internal: m_alloc_one(rdi=gpu_ctx, rsi=va, rdx=size, ecx=flags, r8=&handle, r9d=do_mmap)
; Note: if do_mmap == 2, mmaps (size / 2) bytes (used for KFD_MEM_AQL_QUEUE 2x wrap BO).
m_alloc_one:
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    mov rbp,rdi                 ; GpuCtx*
    mov r12,rsi                 ; va
    mov r13,rdx                 ; size
    mov r14d,ecx                ; flags
    mov r15,r8                  ; &handle
    mov ebx,r9d                 ; do_mmap (0=no, 1=size, 2=size/2)

    lea rdi,[m_ioc_buf]
    xor eax,eax
    mov ecx,16
    rep stosq

    lea rdx,[m_ioc_buf]
    mov [rdx+0],r12
    mov [rdx+8],r13
    mov eax,[rbp + GpuCtx.gpu_id]
    mov [rdx+32],eax
    mov [rdx+36],r14d

    mov edi,[g_fd_kfd]
    mov esi,AMDKFD_IOC_ALLOC_MEMORY_OF_GPU
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .err

    lea rdx,[m_ioc_buf]
    mov rax,[rdx+16]
    mov [r15],rax
    mov r9,[rdx+24]             ; mmap_offset

    test ebx,ebx
    jz .map_gpu
    mov rsi,r13
    cmp ebx,2
    jne .do_mmap
    shr rsi,1                   ; AQL_QUEUE_MEM: mmap 1x ring_size
.do_mmap:
    mov rdi,r12
    mov edx,PROT_READ | PROT_WRITE
    mov r10d,MAP_SHARED | MAP_FIXED
    mov r8d,[rbp + GpuCtx.fd_drm]
    mov eax,SYS_mmap
    syscall
    cmp rax,r12
    jne .mmap_err

.map_gpu:
    lea rdx,[m_ioc_buf]
    mov rax,[r15]
    mov [rdx+0],rax
    lea rax,[rbp + GpuCtx.gpu_id]
    mov [rdx+8],rax
    mov dword [rdx+16],1
    mov dword [rdx+20],0

    mov edi,[g_fd_kfd]
    mov esi,AMDKFD_IOC_MAP_MEMORY_TO_GPU
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .err
    xor eax,eax
    jmp .done
.mmap_err:
    mov rax,-12
.err:
.done:
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_init(edi = n_gpus [1..8]) -> rax (0 ok, <0 error)
; Creates one KFD_QUEUE_TYPE_COMPUTE_AQL (= 2) queue per GPU across all 3 XCCs!
; ----------------------------------------------------------------------------
kfd_mgpu_init:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    cmp edi,1
    jl .bad_n
    cmp edi,MGPU_MAX_GPUS
    jg .bad_n
    mov [g_n_gpus],edi
%ifdef CB_WTRACE
    xor eax,eax                 ; hard-disable PLASM_KPROF in CB_WTRACE builds
%else
    call prof_init              ; eax = 1 if PLASM_KPROF asks for profiling
%endif
    mov [kp_want],eax
    mov [kp_qprop],eax
    test eax,eax
    jz .kp_opts_done
    lea rsi,[kp_env_qprop]      ; PLASM_KPROF_QPROP=0: diagnostic, signals without CP timestamps
    call prof_getenv
    test rax,rax
    jz .kp_opts_done
    cmp byte [rax],'0'
    jne .kp_opts_done
    mov dword [kp_qprop],0
.kp_opts_done:

    ; Zero host-side kernel descriptor cache
    lea rdi,[g_desc_cache]
    xor eax,eax
    mov ecx,(1024 * 2)
    rep stosq

    ; Open /dev/kfd once
    mov edi,AT_FDCWD
    lea rsi,[p_kfd_m]
    mov edx,O_RDWR | O_CLOEXEC
    xor r10d,r10d
    mov eax,SYS_openat
    syscall
    test rax,rax
    js .e2
    mov [g_fd_kfd],eax

    ; Shared GTT VA range starts at 0x0000_0040_0000_0000 (256 GiB mark)
    mov rax,0x0000004000000000
    mov [g_shared_cursor],rax

    xor r12d,r12d               ; g = 0..n_gpus-1
.gpu_lp:
    cmp r12d,[g_n_gpus]
    jge .ok

    ; rbp = &g_gpus[g]
    mov eax,r12d
    shl eax,8                   ; * 256
    lea rbp,[g_gpus]
    add rbp,rax

    ; 1. Read gpu_id from sysfs
    lea rbx,[p_gpu_id_tbl]
    mov rsi,[rbx + r12*8]
    mov edi,AT_FDCWD
    mov edx,O_RDONLY
    xor r10d,r10d
    mov eax,SYS_openat
    syscall
    test rax,rax
    js .e1
    mov r13,rax
    mov rdi,r13
    lea rsi,[m_sysfs_buf]
    mov edx,63
    mov eax,SYS_read
    syscall
    test rax,rax
    jle .e1
    mov byte [m_sysfs_buf+rax],0
    mov rdi,r13
    mov eax,SYS_close
    syscall
    lea rdi,[m_sysfs_buf]
    call m_parse_u32
    mov [rbp + GpuCtx.gpu_id],eax
    lea rbx,[g_all_gpu_ids]
    mov [rbx + r12*4],eax

    ; 1b. Parse topology properties for this GPU
    mov eax,128
    add eax,r12d
    mov [m_drm_minor],eax
    mov dword [m_cwsr_sz],MGPU_CWSR_DEF_SZ
    mov dword [m_ctl_sz],MGPU_CTL_DEF_SZ
    mov dword [m_num_xcc],1
    mov dword [m_simd_cnt],384
    mov dword [m_simd_pcu],4

    lea rbx,[p_props_tbl]
    mov rsi,[rbx + r12*8]
    mov edi,AT_FDCWD
    mov edx,O_RDONLY
    xor r10d,r10d
    mov eax,SYS_openat
    syscall
    test rax,rax
    js .props_done
    mov r13,rax
    mov rdi,r13
    lea rsi,[m_sysfs_buf]
    mov edx,2047
    mov eax,SYS_read
    syscall
    test rax,rax
    jle .props_close
    mov byte [m_sysfs_buf+rax],0

    lea rdi,[m_sysfs_buf]
    lea rsi,[k_m_drm_minor]
    call m_parse_prop_u32
    test eax,eax
    jz .mp_cwsr
    mov [m_drm_minor],eax
.mp_cwsr:
    lea rdi,[m_sysfs_buf]
    lea rsi,[k_m_cwsr_sz]
    call m_parse_prop_u32
    test eax,eax
    jz .mp_ctl
    mov [m_cwsr_sz],eax
.mp_ctl:
    lea rdi,[m_sysfs_buf]
    lea rsi,[k_m_ctl_sz]
    call m_parse_prop_u32
    test eax,eax
    jz .mp_xcc
    mov [m_ctl_sz],eax
.mp_xcc:
    lea rdi,[m_sysfs_buf]
    lea rsi,[k_m_num_xcc]
    call m_parse_prop_u32
    test eax,eax
    jz .mp_simd
    mov [m_num_xcc],eax
.mp_simd:
    lea rdi,[m_sysfs_buf]
    lea rsi,[k_m_simd_cnt]
    call m_parse_prop_u32
    test eax,eax
    jz .mp_spcu
    mov [m_simd_cnt],eax
.mp_spcu:
    lea rdi,[m_sysfs_buf]
    lea rsi,[k_m_simd_per_cu]
    call m_parse_prop_u32
    test eax,eax
    jz .props_close
    mov [m_simd_pcu],eax
.props_close:
    mov rdi,r13
    mov eax,SYS_close
    syscall
.props_done:
    ; Exact amdgpu 7.2.4 CWSR BO size + max_cu_id:
    ; total_cu = simd_count / simd_per_cu
    ; max_cu_id = total_cu - 1
    ; cu_per_xcc = total_cu / num_xcc
    ; cwsr_alloc_sz = ALIGN((cwsr_size + cu_per_xcc * 2048) * num_xcc, 4096)
    mov eax,[m_simd_cnt]
    xor edx,edx
    div dword [m_simd_pcu]
    mov ecx,eax
    dec ecx
    mov [m_max_cu_id],ecx
    xor edx,edx
    div dword [m_num_xcc]
    shl eax,11
    add eax,[m_cwsr_sz]
    mov ecx,[m_num_xcc]
    imul rax,rcx
    add rax,4095
    and rax,-4096
    mov [m_cwsr_alloc_sz],rax

    ; 2. Open /dev/dri/renderD<drm_render_minor>
    lea rdi,[m_render_path]
    mov esi,[m_drm_minor]
    call m_fmt_render_path
    mov edi,AT_FDCWD
    lea rsi,[m_render_path]
    mov edx,O_RDWR | O_CLOEXEC
    xor r10d,r10d
    mov eax,SYS_openat
    syscall
    test rax,rax
    js .e3
    mov [rbp + GpuCtx.fd_drm],eax

    ; 3. Acquire VM for this GPU
    lea rdx,[m_ioc_buf]
    mov eax,[rbp + GpuCtx.fd_drm]
    mov [rdx+0],eax
    mov eax,[rbp + GpuCtx.gpu_id]
    mov [rdx+4],eax
    mov edi,[g_fd_kfd]
    mov esi,AMDKFD_IOC_ACQUIRE_VM
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .e4

    ; 4. Assign non-overlapping VA aperture per GPU:
    ; GPU g internal base = 0x10_0000_0000 + g * 0x04_0000_0000 (16 GiB stride for ring/cwsr)
    ; GPU g VRAM bump = 0x100_0000_0000 + g * 0x80_0000_0000 (512 GiB stride per GPU!)
    mov rax,r12
    shl rax,34                  ; g * 16 GiB
    mov rcx,0x0000001000000000
    add rax,rcx
    mov [rbp + GpuCtx.va_ring],rax
    add rax,0x00400000
    mov [rbp + GpuCtx.va_eop],rax
    add rax,0x00100000
    mov [rbp + GpuCtx.va_ptrs],rax
    add rax,0x00100000
    mov [rbp + GpuCtx.va_sig],rax
    add rax,0x00100000
    mov [rbp + GpuCtx.va_cwsr],rax

    mov rax,r12
    shl rax,39                  ; g * 512 GiB
    mov rcx,0x0000010000000000
    add rax,rcx
    mov [rbp + GpuCtx.va_cursor],rax

    ; 5. Allocate AQL ring (2 * MGPU_AQL_RING_SIZE with KFD_MEM_AQL_QUEUE, mmap 1x ring_size)
    mov rdi,rbp
    mov rsi,[rbp + GpuCtx.va_ring]
    mov rdx,MGPU_AQL_RING_ALLOC
    mov ecx,(KFD_ALLOC_GTT_EXEC | KFD_MEM_AQL_QUEUE)
    lea r8,[rbp + GpuCtx.h_ring]
    mov r9d,2                   ; do_mmap = 2 -> mmap 1x MGPU_AQL_RING_SIZE
    call m_alloc_one
    test rax,rax
    js .e6

    ; EOP (4 KiB VRAM exec)
    mov rdi,rbp
    mov rsi,[rbp + GpuCtx.va_eop]
    mov rdx,MGPU_EOP_SIZE
    mov ecx,(KFD_MEM_VRAM | KFD_MEM_WRITABLE | KFD_MEM_EXECUTABLE | KFD_MEM_NO_SUBSTITUTE)
    lea r8,[rbp + GpuCtx.h_eop]
    xor r9d,r9d
    call m_alloc_one
    test rax,rax
    js .e7

    ; amd_queue_t page (4 KiB coherent GTT)
    mov rdi,rbp
    mov rsi,[rbp + GpuCtx.va_ptrs]
    mov rdx,4096
    mov ecx,KFD_ALLOC_GTT_EXEC
    lea r8,[rbp + GpuCtx.h_ptrs]
    mov r9d,1
    call m_alloc_one
    test rax,rax
    js .e8

    ; amd_signal_t page (4 KiB coherent GTT)
    mov rdi,rbp
    mov rsi,[rbp + GpuCtx.va_sig]
    mov rdx,4096
    mov ecx,KFD_ALLOC_GTT_EXEC
    lea r8,[rbp + GpuCtx.h_sig]
    mov r9d,1
    call m_alloc_one
    test rax,rax
    js .e8

    ; CWSR buffer
    mov rdi,rbp
    mov rsi,[rbp + GpuCtx.va_cwsr]
    mov rdx,[m_cwsr_alloc_sz]
    mov ecx,(KFD_MEM_GTT | KFD_MEM_WRITABLE | KFD_MEM_PUBLIC | KFD_MEM_COHERENT)
    lea r8,[rbp + GpuCtx.h_cwsr]
    xor r9d,r9d
    call m_alloc_one
    test rax,rax
    js .e9

    ; Zero AQL ring, amd_queue_t, amd_signal_t
    mov rdi,[rbp + GpuCtx.va_ring]
    xor eax,eax
    mov ecx,MGPU_AQL_RING_SIZE / 8
    rep stosq
    mov rdi,[rbp + GpuCtx.va_ptrs]
    mov ecx,4096 / 8
    rep stosq
    mov rdi,[rbp + GpuCtx.va_sig]
    mov ecx,4096 / 8
    rep stosq

    ; Initialize every AQL ring slot header to HSA_PACKET_TYPE_INVALID (1)
    mov rdi,[rbp + GpuCtx.va_ring]
    mov ecx,MGPU_AQL_RING_PKTS
.init_ring_lp:
    mov word [rdi],AQL_HDR_INVALID
    add rdi,64
    dec ecx
    jnz .init_ring_lp

    ; Initialize amd_queue_t at va_ptrs
    mov rbx,[rbp + GpuCtx.va_ptrs]
    mov dword [rbx + AMD_Q_TYPE],0
    mov dword [rbx + AMD_Q_FEATURES],1
    mov rax,[rbp + GpuCtx.va_ring]
    mov [rbx + AMD_Q_BASE_ADDR],rax
    mov dword [rbx + AMD_Q_SIZE],MGPU_AQL_RING_PKTS
    mov eax,[m_max_cu_id]
    mov [rbx + AMD_Q_MAX_CU_ID],eax
    mov dword [rbx + AMD_Q_MAX_WAVE_ID],15
    mov dword [rbx + AMD_Q_READ_DISP_OFF],AMD_Q_READ_DISP_ID
    cmp dword [kp_qprop],0
    je .no_qprof
    or dword [rbx + AMD_Q_PROPERTIES],AMD_QP_ENABLE_PROFILING
.no_qprof:

    ; Initialize amd_signal_t at va_sig
    mov rbx,[rbp + GpuCtx.va_sig]
    mov qword [rbx + AMD_SIG_KIND],1
    mov qword [rbx + AMD_SIG_VALUE],0

    mov qword [rbp + GpuCtx.wptr_val],0
    mov qword [rbp + GpuCtx.last_kick_wptr],0
    mov qword [rbp + GpuCtx.last_desc_va],0
    mov dword [rbp + GpuCtx.last_lds],0xFFFFFFFF
    mov dword [rbp + GpuCtx.last_block_x],0
    mov dword [rbp + GpuCtx.queued_disps],0
    mov qword [rbp + GpuCtx.ib_va],0
    mov dword [rbp + GpuCtx.ib_max_dw],0
    mov dword [rbp + GpuCtx.ib_dw_count],0
    mov dword [rbp + GpuCtx.ib_rec_mode],0

    ; 6. Create 3-XCC AQL compute queue (KFD_QUEUE_TYPE_COMPUTE_AQL = 2)
    lea rdi,[m_ioc_buf]
    xor eax,eax
    mov ecx,16
    rep stosq
    lea rdx,[m_ioc_buf]
    mov rax,[rbp + GpuCtx.va_ring]
    mov [rdx+0],rax                         ; ring_base_address
    mov rax,[rbp + GpuCtx.va_ptrs]
    lea rcx,[rax + AMD_Q_WRITE_DISP_ID]
    mov [rdx+8],rcx                         ; write_pointer_address
    lea rcx,[rax + AMD_Q_READ_DISP_ID]
    mov [rdx+16],rcx                        ; read_pointer_address
    mov dword [rdx+32],MGPU_AQL_RING_SIZE   ; ring_size
    mov eax,[rbp + GpuCtx.gpu_id]
    mov [rdx+36],eax                        ; gpu_id
    mov dword [rdx+40],KFD_QUEUE_TYPE_COMPUTE_AQL ; queue_type = 2
    mov dword [rdx+44],100                  ; queue_percentage
    mov dword [rdx+48],7                    ; queue_priority
    mov rax,[rbp + GpuCtx.va_eop]
    mov [rdx+56],rax                        ; eop_buffer_address
    mov qword [rdx+64],MGPU_EOP_SIZE        ; eop_buffer_size
    mov rax,[rbp + GpuCtx.va_cwsr]
    mov [rdx+72],rax                        ; ctx_save_restore_address
    mov eax,[m_cwsr_sz]
    mov [rdx+80],eax                        ; ctx_save_restore_size
    mov eax,[m_ctl_sz]
    mov [rdx+84],eax                        ; ctl_stack_size

    mov edi,[g_fd_kfd]
    mov esi,AMDKFD_IOC_CREATE_QUEUE
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .e10
    mov eax,[m_ioc_buf+52]
    mov [rbp + GpuCtx.queue_id],eax
    mov rbx,[rbp + GpuCtx.va_ptrs]
    mov [rbx + AMD_Q_ID],rax

    ; 7. Map BAR2 doorbell
    mov r13,[m_ioc_buf+24]
    mov r9,r13
    and r9,-4096
    and r13,4095
    xor edi,edi
    mov rsi,8192
    mov edx,PROT_READ | PROT_WRITE
    mov r10d,MAP_SHARED
    mov r8d,[g_fd_kfd]
    mov eax,SYS_mmap
    syscall
    test rax,rax
    js .e11
    add rax,r13
    mov [rbp + GpuCtx.doorbell_ptr],rax
    mov rbx,[rbp + GpuCtx.va_ptrs]
    mov [rbx + AMD_Q_DOORBELL_SIG],rax
    sfence

    inc r12d
    jmp .gpu_lp

.ok:
    cmp dword [kp_want],0
    je .ok_noprof
    call kp_setup
.ok_noprof:
%ifdef CB_WTRACE
    push rbp
    mov rbp,rsp
    and rsp,-16
    mov edi,[g_n_gpus]
    call wtrace_init
    mov rsp,rbp
    pop rbp
    movsxd rax,eax
    test rax,rax
    js .ret                     ; fail-closed if wtrace_init returned negative error
%endif
    xor eax,eax
    jmp .ret
.bad_n: mov rax,-100
        jmp .ret
.e1:  mov rax,-1
      jmp .ret
.e2:  mov rax,-2
      jmp .ret
.e3:  mov rax,-3
      jmp .ret
.e4:  mov rax,-4
      jmp .ret
.e6:  mov rax,-6
      jmp .ret
.e7:  mov rax,-7
      jmp .ret
.e8:  mov rax,-8
      jmp .ret
.e9:  mov rax,-9
      jmp .ret
.e10: mov rax,-10
      jmp .ret
.e11: mov rax,-11
.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_alloc_vram(edi = gpu, rsi = size, edx = flags) -> rax = va (0 fail)
; ----------------------------------------------------------------------------
kfd_mgpu_alloc_vram:
    push rbx
    push rbp
    push r12
    sub rsp,16

    shl edi,8
    lea rbp,[g_gpus]
    add rbp,rdi

    add rsi,4095
    and rsi,-4096
    mov r12,rsi

    mov rbx,[rbp + GpuCtx.va_cursor]
    mov rax,r12
    add rax,0xFFFF
    and rax,-0x10000
    add rax,rbx
    mov [rbp + GpuCtx.va_cursor],rax

    xor r9d,r9d
    test edx,KFD_MEM_PUBLIC
    jz .no_cpu
    mov r9d,1
.no_cpu:
    mov rdi,rbp
    mov rsi,rbx
    mov ecx,edx
    mov rdx,r12
    lea r8,[rsp]
    call m_alloc_one
    test rax,rax
    js .fail
    mov rax,rbx
    jmp .out
.fail:
    xor eax,eax
.out:
    add rsp,16
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_alloc_vram_p2p(edi = owner_gpu, rsi = size) -> rax = va (0 fail)
; Allocates KFD_ALLOC_VRAM_PUBLIC on owner_gpu, mmaps to CPU via owner_gpu's
; fd_drm, and maps into ALL g_n_gpus simultaneously via XGMI P2P.
; ----------------------------------------------------------------------------
kfd_mgpu_alloc_vram_p2p:
    push rbx
    push rbp
    push r12
    sub rsp,16

    cmp edi,[g_n_gpus]
    jae .fail

    mov eax,edi
    shl eax,8
    lea rbp,[g_gpus]
    add rbp,rax

    add rsi,4095
    and rsi,-4096
    mov r12,rsi

    mov rbx,[rbp + GpuCtx.va_cursor]
    mov rax,r12
    add rax,0xFFFF
    and rax,-0x10000
    add rax,rbx
    mov [rbp + GpuCtx.va_cursor],rax

    lea rdi,[m_ioc_buf]
    xor eax,eax
    mov ecx,16
    rep stosq
    lea rdx,[m_ioc_buf]
    mov [rdx+0],rbx
    mov [rdx+8],r12
    mov eax,[rbp + GpuCtx.gpu_id]
    mov [rdx+32],eax
    mov dword [rdx+36],KFD_ALLOC_VRAM_PUBLIC

    mov edi,[g_fd_kfd]
    mov esi,AMDKFD_IOC_ALLOC_MEMORY_OF_GPU
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .fail

    lea rdx,[m_ioc_buf]
    mov rax,[rdx+16]
    mov [rsp],rax               ; handle
    mov r9,[rdx+24]             ; mmap_offset

    ; CPU mmap at identical VA via owner_gpu's fd_drm
    mov rdi,rbx
    mov rsi,r12
    mov edx,PROT_READ | PROT_WRITE
    mov r10d,MAP_SHARED | MAP_FIXED
    mov r8d,[rbp + GpuCtx.fd_drm]
    mov eax,SYS_mmap
    syscall
    cmp rax,rbx
    jne .fail

    ; Map into ALL g_n_gpus simultaneously (XGMI peer HBM4)
    lea rdx,[m_ioc_buf]
    mov rax,[rsp]
    mov [rdx+0],rax
    lea rax,[g_all_gpu_ids]
    mov [rdx+8],rax
    mov eax,[g_n_gpus]
    mov [rdx+16],eax
    mov dword [rdx+20],0

    mov edi,[g_fd_kfd]
    mov esi,AMDKFD_IOC_MAP_MEMORY_TO_GPU
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .fail

    mov rax,rbx
    jmp .out
.fail:
    xor eax,eax
.out:
    add rsp,16
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_alloc_shared(rdi = size) -> rax = va (coherent exec GTT mapped to ALL GPUs!)
; Includes +4096 B zeroed guard padding to prevent gfx1250 I-cache prefetcher
; page faults past s_endpgm on kernel .bin allocations.
; ----------------------------------------------------------------------------
kfd_mgpu_alloc_shared:
    push rbx
    push r12
    sub rsp,16

    ; Page-align (size + 4096) for gfx1250 I-cache prefetcher guard page
    add rdi,8191
    and rdi,-4096
    mov r12,rdi

    mov rbx,[g_shared_cursor]
    mov rax,r12
    add rax,0xFFFF
    and rax,-0x10000
    add rax,rbx
    mov [g_shared_cursor],rax

    lea rdi,[m_ioc_buf]
    xor eax,eax
    mov ecx,16
    rep stosq
    lea rdx,[m_ioc_buf]
    mov [rdx+0],rbx
    mov [rdx+8],r12
    mov eax,[g_gpus + GpuCtx.gpu_id]
    mov [rdx+32],eax
    mov dword [rdx+36],KFD_ALLOC_GTT_EXEC

    mov edi,[g_fd_kfd]
    mov esi,AMDKFD_IOC_ALLOC_MEMORY_OF_GPU
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .fail

    lea rdx,[m_ioc_buf]
    mov rax,[rdx+16]
    mov [rsp],rax               ; handle
    mov r9,[rdx+24]             ; mmap_offset

    ; CPU mmap at identical VA
    mov rdi,rbx
    mov rsi,r12
    mov edx,PROT_READ | PROT_WRITE
    mov r10d,MAP_SHARED | MAP_FIXED
    mov r8d,[g_gpus + GpuCtx.fd_drm]
    mov eax,SYS_mmap
    syscall
    cmp rax,rbx
    jne .fail

    ; Zero the trailing 4 KiB guard page
    lea rdi,[rbx + r12 - 4096]
    xor eax,eax
    mov ecx,4096 / 8
    rep stosq

    ; Map into ALL n_gpus simultaneously!
    lea rdx,[m_ioc_buf]
    mov rax,[rsp]
    mov [rdx+0],rax
    lea rax,[g_all_gpu_ids]
    mov [rdx+8],rax
    mov eax,[g_n_gpus]
    mov [rdx+16],eax
    mov dword [rdx+20],0

    mov edi,[g_fd_kfd]
    mov esi,AMDKFD_IOC_MAP_MEMORY_TO_GPU
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .fail

    mov rax,rbx
    jmp .out
.fail:
    xor eax,eax
.out:
    add rsp,16
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_enqueue(edi = gpu, rsi = desc_va, rdx = kernarg_va,
; ecx = grid_x, r8d = block_x, r9d = lds_bytes)
; Emits a 64-byte HSA_PACKET_TYPE_KERNEL_DISPATCH (type=2) AQL packet onto
; GPU `edi` (or into active IB buffer if ib_rec_mode == 1).
;
; Header fence scopes:
; - First dispatch after sync (queued_disps == 0): SYSTEM acquire & release
; so host-written inputs/kernargs are visible across all 3 XCCs.
; - kfd_mgpu_enqueue: barrier=1, acq=AGENT, rel=AGENT (0x0B02)
; - kfd_mgpu_enqueue_sys: barrier=1, acq=SYSTEM, rel=SYSTEM (0x1502)
; - kfd_mgpu_enqueue_nobar: barrier=0, acq=NONE, rel=AGENT (0x0802)
; - kfd_mgpu_enqueue_csbar: barrier=1, acq=AGENT, rel=AGENT (0x0B02)
; ----------------------------------------------------------------------------
kfd_mgpu_set_csbar_mode:
    mov [g_csbar_default],edi
    ret

kfd_mgpu_enqueue_sys:
    push rbx
    push rbp
    mov r11d,AQL_HDR_DISP_SYS
    jmp kfd_mgpu_enqueue.enq_common

kfd_mgpu_enqueue_nobar:
    push rbx
    push rbp
    mov r11d,AQL_HDR_DISP_NOBAR
    jmp kfd_mgpu_enqueue.enq_common

kfd_mgpu_enqueue_norel:
    push rbx
    push rbp
    mov r11d,AQL_HDR_DISP_AGENT_NOREL
    jmp kfd_mgpu_enqueue.enq_common

kfd_mgpu_enqueue_nobar_norel:
    push rbx
    push rbp
    mov r11d,AQL_HDR_DISP_NOBAR_NOREL
    jmp kfd_mgpu_enqueue.enq_common

kfd_mgpu_enqueue_csbar:
    push rbx
    push rbp
    mov r11d,AQL_HDR_DISP_CSBAR
    jmp kfd_mgpu_enqueue.enq_common

kfd_mgpu_enqueue:
    push rbx
    push rbp
    mov r11d,AQL_HDR_DISP_AGENT

.enq_common:
    mov eax,edi
    shl eax,8
    lea rbp,[g_gpus]
    add rbp,rax                 ; rbp = &g_gpus[gpu]

    ; First dispatch in a batch uses SYSTEM scope to flush/invalidate host writes
    cmp dword [rbp + GpuCtx.queued_disps],0
    jne .hdr_ready
    mov r11d,AQL_HDR_DISP_SYS
.hdr_ready:

    ; Select destination slot: IB recording buffer or live AQL ring
    cmp dword [rbp + GpuCtx.ib_rec_mode],0
    jne .ib_target

    mov r10,[rbp + GpuCtx.wptr_val]
    mov eax,r10d
    and eax,MGPU_AQL_RING_MASK
    shl rax,6                   ; slot * 64
    mov rbx,[rbp + GpuCtx.va_ring]
    add rbx,rax
    inc r10
    mov [rbp + GpuCtx.wptr_val],r10
    jmp .emit_pkt

.ib_target:
    mov eax,[rbp + GpuCtx.ib_dw_count]
    lea r10d,[eax + 16]         ; 1 AQL packet = 16 dwords (64 bytes)
    cmp r10d,[rbp + GpuCtx.ib_max_dw]
    ja .enq_done                ; overflow guard
    mov rbx,[rbp + GpuCtx.ib_va]
    lea rbx,[rbx + rax*4]
    mov [rbp + GpuCtx.ib_dw_count],r10d

.emit_pkt:
    ; Fill 64-byte aql_dispatch_pkt_t at [rbx]; write header LAST!
    mov word  [rbx + 0x02],1            ; setup = 1 (1D)
    mov word  [rbx + 0x04],r8w          ; workgroup_size_x = block_x
    mov word  [rbx + 0x06],1            ; workgroup_size_y = 1
    mov word  [rbx + 0x08],1            ; workgroup_size_z = 1
    mov word  [rbx + 0x0A],0            ; reserved0 = 0
    mov dword [rbx + 0x0C],ecx          ; grid_size_x = grid_x (total work-items)
    mov dword [rbx + 0x10],1            ; grid_size_y = 1
    mov dword [rbx + 0x14],1            ; grid_size_z = 1
    ; Host-cached lookup of desc[0..7] = {group_segment_fixed_size, private_segment_fixed_size}
    mov rax,rsi
    shr rax,12
    mov r10,rsi
    shr r10,22
    xor rax,r10
    and eax,1023
    shl rax,4
    lea r10,[g_desc_cache]
    add r10,rax
    cmp qword [r10],rsi
    je .desc_hit
    mov rax,[rsi]                       ; single 64-bit VRAM read on cold miss
    mov [r10],rsi
    mov [r10 + 8],rax
    jmp .desc_ready
.desc_hit:
    mov rax,[r10 + 8]
.desc_ready:
    mov r10,rax
    shr r10,32
    mov dword [rbx + 0x18],r10d         ; private_segment_size
    cmp r9d,eax
    cmova eax,r9d                       ; max(lds_bytes, desc.group_segment_fixed_size)
    mov dword [rbx + 0x1C],eax          ; group_segment_size
    mov qword [rbx + 0x20],rsi          ; kernel_object = desc_va
    mov qword [rbx + 0x28],rdx          ; kernarg_address = kernarg_va
    mov qword [rbx + 0x30],0            ; reserved2 = 0
    mov qword [rbx + 0x38],0            ; completion_signal = 0
    cmp dword [g_prof_on],0
    jne .prof_hook
.prof_back:
%ifdef CB_WTRACE
    cmp dword [g_wtrace_on],0
    jne .wtrace_hook
.wtrace_back:
%endif
    ; Release-store header LAST (x86-64 TSO guarantees prior stores are visible)
    mov word  [rbx + 0x00],r11w

    inc dword [rbp + GpuCtx.queued_disps]

.enq_done:
    pop rbp
    pop rbx
    ret

%ifdef CB_WTRACE
.wtrace_hook:
    cmp dword [rbp + GpuCtx.ib_rec_mode],0
    jne .wtrace_back
    pushfq
    push rax
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    push rbp
    mov rbp,rsp
    and rsp,-16
    sub rsp,16
    mov eax,[g_prof_tag]
    mov [rsp + 0],rax               ; arg7: tag
    mov eax,[g_prof_step]
    mov [rsp + 8],rax               ; arg8: step
    movzx r9d,r11w
    shr r9d,8
    and r9d,PROF_F_BARRIER          ; arg6: flags
    ; edi=gpu, rsi=code_va, rdx=ka_va, ecx=grid_x, r8d=block_x already in place!
    call wtrace_on_enqueue
    mov rsp,rbp
    pop rbp
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rax
    popfq
    jmp .wtrace_back
%endif

.prof_hook:
    ; Profiling on. IB recording: park the current tag in reserved2 (+0x30) so
    ; replays keep the layer/phase of the recording. Live ring: own signal.
    cmp dword [rbp + GpuCtx.ib_rec_mode],0
    jne .prof_rec
    push rdx
    push r9
    movzx edx,r11w
    shr edx,8
    and edx,PROF_F_BARRIER
    mov r9d,[g_prof_tag]
    call prof_dispatch_signal           ; edi gpu, rsi desc, ecx grid_x, r8d wg_x
    mov [rbx + 0x38],rax
    pop r9
    pop rdx
    jmp .prof_back
.prof_rec:
    mov eax,[g_prof_tag]
    mov [rbx + 0x30],rax
    jmp .prof_back

; ----------------------------------------------------------------------------
; kfd_mgpu_ib_alloc(edi = gpu, rsi = bytes) -> rax = va (0 on failure)
; Allocates a GTT-coherent AQL packet replay buffer mapped to CPU and GPU `edi`.
; ----------------------------------------------------------------------------
kfd_mgpu_ib_alloc:
    cmp edi,[g_n_gpus]
    jae .bad
    mov edx,KFD_ALLOC_GTT_EXEC
    jmp kfd_mgpu_alloc_vram
.bad:
    xor eax,eax
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_ib_begin(edi = gpu, rsi = ib_va, edx = max_bytes) -> void
; Redirects kfd_mgpu_enqueue* on `gpu` into [ib_va .. ib_va+max_bytes).
; ----------------------------------------------------------------------------
kfd_mgpu_ib_begin:
    cmp edi,[g_n_gpus]
    jae .ret
    mov eax,edi
    shl eax,8
    lea rcx,[g_gpus]
    add rcx,rax
    shr edx,2                   ; max_bytes -> max_dwords
    mov [rcx + GpuCtx.ib_va],rsi
    mov [rcx + GpuCtx.ib_max_dw],edx
    mov dword [rcx + GpuCtx.ib_dw_count],0
    mov dword [rcx + GpuCtx.ib_rec_mode],1
    mov dword [rcx + GpuCtx.queued_disps],0
.ret:
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_ib_end(edi = gpu) -> eax = ib_dw_count (n_pkts * 16)
; Restores live AQL ring emission on `gpu` and returns recorded dword count.
; ----------------------------------------------------------------------------
kfd_mgpu_ib_end:
    cmp edi,[g_n_gpus]
    jae .bad
    mov eax,edi
    shl eax,8
    lea rcx,[g_gpus]
    add rcx,rax
    mov eax,[rcx + GpuCtx.ib_dw_count]
    mov dword [rcx + GpuCtx.ib_rec_mode],0
    mov qword [rcx + GpuCtx.ib_va],0
    mov dword [rcx + GpuCtx.queued_disps],0
    sfence
    ret
.bad:
    xor eax,eax
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_enqueue_ib(edi = gpu, rsi = ib_va, edx = ib_dw_count) -> void
; Replays recorded 64-byte AQL packets from `ib_va` into GPU `edi`'s live AQL
; ring, writing each packet's header LAST with release order.
; ----------------------------------------------------------------------------
kfd_mgpu_enqueue_ib:
    push rbx
    push rbp
    push r12

    cmp edi,[g_n_gpus]
    jae .done
    test rsi,rsi
    jz .done
    shr edx,4                   ; ib_dw_count / 16 = n_pkts
    test edx,edx
    jz .done

    mov eax,edi
    shl eax,8
    lea rbp,[g_gpus]
    add rbp,rax                 ; rbp = &g_gpus[gpu]

    mov r10,[rbp + GpuCtx.wptr_val]
    mov r11,[rbp + GpuCtx.va_ring]
    mov r12d,edx                ; n_pkts
    cmp dword [g_prof_on],0
    jne .prof_copy

.copy_lp:
    mov eax,r10d
    and eax,MGPU_AQL_RING_MASK
    shl rax,6
    lea rbx,[r11 + rax]         ; dst = &ring[wptr & MASK]

    ; Copy payload bytes +0x08..+0x3F (7 qwords)
    mov rax,[rsi + 0x08]
    mov [rbx + 0x08],rax
    mov rax,[rsi + 0x10]
    mov [rbx + 0x10],rax
    mov rax,[rsi + 0x18]
    mov [rbx + 0x18],rax
    mov rax,[rsi + 0x20]
    mov [rbx + 0x20],rax
    mov rax,[rsi + 0x28]
    mov [rbx + 0x28],rax
    mov rax,[rsi + 0x30]
    mov [rbx + 0x30],rax
    mov rax,[rsi + 0x38]
    mov [rbx + 0x38],rax

    ; Copy setup (+0x02) and wg_x/wg_y (+0x04)
    mov ax,[rsi + 0x02]
    mov [rbx + 0x02],ax
    mov eax,[rsi + 0x04]
    mov [rbx + 0x04],eax

    ; Write header (+0x00) LAST!
    mov ax,[rsi + 0x00]
    mov [rbx + 0x00],ax

    inc r10
    add rsi,64
    dec edx
    jnz .copy_lp

.copy_done:
    mov [rbp + GpuCtx.wptr_val],r10
    add [rbp + GpuCtx.queued_disps],r12d

.done:
    pop r12
    pop rbp
    pop rbx
    ret

.prof_copy:
    ; Profiled replay: same copy, but each packet gets a fresh completion signal
    ; (+0x38) and reserved2 (+0x30, the tag parked at record time) is cleared.
    PROF_HOST prof_host_begin, kp_n_ib_copy
    push rcx
    push r8
    push r9
    push r13
    push r14
    mov r13,rsi
    mov r14d,edx
.prof_copy_lp:
    mov eax,r10d
    and eax,MGPU_AQL_RING_MASK
    shl rax,6
    lea rbx,[r11 + rax]
    mov rax,[r13 + 0x08]
    mov [rbx + 0x08],rax
    mov rax,[r13 + 0x10]
    mov [rbx + 0x10],rax
    mov rax,[r13 + 0x18]
    mov [rbx + 0x18],rax
    mov rax,[r13 + 0x20]
    mov [rbx + 0x20],rax
    mov rax,[r13 + 0x28]
    mov [rbx + 0x28],rax
    mov qword [rbx + 0x30],0
    mov rsi,[r13 + 0x20]
    movzx edx,word [r13 + 0x00]
    shr edx,8
    and edx,PROF_F_BARRIER
    or edx,PROF_F_REPLAY
    mov ecx,[r13 + 0x0C]
    movzx r8d,word [r13 + 0x04]
    mov r9d,[r13 + 0x30]
    call prof_dispatch_signal
    mov [rbx + 0x38],rax
    mov ax,[r13 + 0x02]
    mov [rbx + 0x02],ax
    mov eax,[r13 + 0x04]
    mov [rbx + 0x04],eax
    mov ax,[r13 + 0x00]
    mov [rbx + 0x00],ax
    inc r10
    add r13,64
    dec r14d
    jnz .prof_copy_lp
    pop r14
    pop r13
    pop r9
    pop r8
    pop rcx
    PROF_HOST prof_host_end, kp_n_ib_copy
    jmp .copy_done

; ----------------------------------------------------------------------------
; kfd_mgpu_enqueue_ib_all_split(rdi = ib_va_arr, rsi = ib_dw_arr,
; edx = n_gpus, ecx = head_pkts) -> void
; Enqueues recorded AQL packets across all `n_gpus` GPUs. When `head_pkts > 0`,
; enqueues the first `head_pkts` packets per GPU, calls `kfd_mgpu_kick_all`
; (early doorbell), and then enqueues the remaining tail packets.
; When `head_pkts == 0`, performs a single pass with no early doorbell.
; ----------------------------------------------------------------------------
kfd_mgpu_enqueue_ib_all_split:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12,rdi                 ; ib_va_arr (qword[n_gpus])
    mov r13,rsi                 ; ib_dw_arr (dword[n_gpus])
    mov r14d,edx                ; n_gpus
    mov r15d,ecx                ; head_pkts

    test r15d,r15d
    jnz .split_path

    ; Baseline single-pass enqueue (head_pkts == 0)
    xor ebx,ebx
.single_lp:
    cmp ebx,r14d
    jge .split_done
    mov edi,ebx
    mov rsi,[r12 + rbx*8]
    mov edx,[r13 + rbx*4]
    call kfd_mgpu_enqueue_ib
    inc ebx
    jmp .single_lp

.split_path:
    cmp r15d,4096               ; guard against 32-bit shift overflow
    jbe .head_ok
    mov r15d,4096
.head_ok:
    mov ebp,r15d
    shl ebp,4                   ; ebp = head_dw = head_pkts * 16

    ; Pass 1: enqueue up to head_dw dwords per GPU
    xor ebx,ebx
.p1_lp:
    cmp ebx,r14d
    jge .p1_kick
    mov edx,[r13 + rbx*4]
    cmp edx,ebp
    jbe .p1_enq
    mov edx,ebp
.p1_enq:
    mov edi,ebx
    mov rsi,[r12 + rbx*8]
    call kfd_mgpu_enqueue_ib
    inc ebx
    jmp .p1_lp

.p1_kick:
    call kfd_mgpu_kick_all

    ; Pass 2: enqueue remaining tail dwords per GPU
    xor ebx,ebx
.p2_lp:
    cmp ebx,r14d
    jge .split_done
    mov edx,[r13 + rbx*4]
    sub edx,ebp
    jbe .p2_next
    mov eax,ebp
    shl rax,2                   ; head_dw * 4 = head_pkts * 64 bytes
    mov rsi,[r12 + rbx*8]
    add rsi,rax
    mov edi,ebx
    call kfd_mgpu_enqueue_ib
.p2_next:
    inc ebx
    jmp .p2_lp

.split_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_kick_all -> updates amd_queue.write_dispatch_id & rings BAR2
; 64-bit AQL doorbell (wptr - 1) on all GPUs with new
; packets. Two-pass batching reduces 10 sfences -> 2
; and tightens 8-GPU Lamport launch lockstep.
; ----------------------------------------------------------------------------
kfd_mgpu_kick_all:
    xor r9d,r9d                 ; bitmask of GPUs with new packets to kick
    xor ecx,ecx
    lea r8,[g_gpus]
.pass1_wptr:
    cmp ecx,[g_n_gpus]
    jge .pass1_done
    mov r10,[r8 + GpuCtx.wptr_val]
    cmp r10,[r8 + GpuCtx.last_kick_wptr]
    je .p1_next
    mov rax,[r8 + GpuCtx.va_ptrs]
    mov [rax + AMD_Q_WRITE_DISP_ID],r10
    bts r9d,ecx
.p1_next:
    add r8,GpuCtx_size
    inc ecx
    jmp .pass1_wptr

.pass1_done:
    test r9d,r9d
    jz .done_nofence
    sfence                      ; flush all AQL packets + write_dispatch_ids once

    xor ecx,ecx
    lea r8,[g_gpus]
.pass2_db:
    cmp ecx,[g_n_gpus]
    jge .done
    bt r9d,ecx
    jnc .p2_next
    mov r10,[r8 + GpuCtx.wptr_val]
    mov [r8 + GpuCtx.last_kick_wptr],r10
    lea r11,[r10 - 1]
    mov rax,[r8 + GpuCtx.doorbell_ptr]
    mov [rax],r11
.p2_next:
    add r8,GpuCtx_size
    inc ecx
    jmp .pass2_db

.done:
    sfence
    PROF_HOST prof_host_mark, kp_n_kick
.done_nofence:
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_sync_all -> appends AQL BARRIER_AND(SYSTEM) with completion_signal
; on all GPUs, kicks doorbells, polls sig->value == 0
; ----------------------------------------------------------------------------
kfd_mgpu_sync_all:
    push rbx
    push rbp
    push r12

    xor r12d,r12d
.emit_lp:
    cmp r12d,[g_n_gpus]
    jge .kick
    mov eax,r12d
    shl eax,8
    lea rbp,[g_gpus]
    add rbp,rax

    ; Reset per-GPU amd_signal_t.value = 1
    mov rdx,[rbp + GpuCtx.va_sig]
    mov qword [rdx + AMD_SIG_VALUE],1

    ; Append 64-byte HSA_PACKET_TYPE_BARRIER_AND (type=3, bar=1, SYS/SYS)
    mov r10,[rbp + GpuCtx.wptr_val]
    mov eax,r10d
    and eax,MGPU_AQL_RING_MASK
    shl rax,6
    mov rbx,[rbp + GpuCtx.va_ring]
    add rbx,rax

    mov word  [rbx + 0x02],0
    mov dword [rbx + 0x04],0
    mov qword [rbx + 0x08],0            ; dep_signal[0]
    mov qword [rbx + 0x10],0            ; dep_signal[1]
    mov qword [rbx + 0x18],0            ; dep_signal[2]
    mov qword [rbx + 0x20],0            ; dep_signal[3]
    mov qword [rbx + 0x28],0            ; dep_signal[4]
    mov qword [rbx + 0x30],0            ; reserved2
    mov qword [rbx + 0x38],rdx          ; completion_signal = va_sig
    ; Write header LAST!
    mov word  [rbx + 0x00],AQL_HDR_BARRIER_AND_SYS

    inc r10
    mov [rbp + GpuCtx.wptr_val],r10
    inc r12d
    jmp .emit_lp

.kick:
    call kfd_mgpu_kick_all
    PROF_HOST prof_host_begin, kp_n_wait

    ; Wait for all GPUs to decrement amd_signal_t.value from 1 -> 0
    xor r12d,r12d
.wait_gpu:
    cmp r12d,[g_n_gpus]
    jge .ok
    mov eax,r12d
    shl eax,8
    lea rbp,[g_gpus]
    add rbp,rax
    mov rbx,[rbp + GpuCtx.va_sig]
    mov rcx,500000000
.spin:
    cmp qword [rbx + AMD_SIG_VALUE],0
    je .next_gpu
    pause
    dec rcx
    jnz .spin
    mov rax,-1
    jmp .ret
.next_gpu:
    mov dword [rbp + GpuCtx.queued_disps],0
    inc r12d
    jmp .wait_gpu

.ok:
    lfence
    cmp dword [g_prof_on],0
    jne .prof_sync
.ok_ret:
    xor eax,eax
.ret:
    pop r12
    pop rbp
    pop rbx
    ret

.prof_sync:
    PROF_HOST prof_host_end, kp_n_wait
    call prof_sync_point        ; every queue drained: harvest when rings are filling up
    jmp .ok_ret

; ----------------------------------------------------------------------------
; kfd_mgpu_now_ns() -> rax = CLOCK_MONOTONIC_RAW nanoseconds
; ----------------------------------------------------------------------------
kfd_mgpu_now_ns:
    sub rsp,24
    mov edi,4                   ; CLOCK_MONOTONIC_RAW
    mov rsi,rsp
    mov eax,228                 ; SYS_clock_gettime
    syscall
    mov rax,[rsp]
    imul rax,rax,1000000000
    add rax,[rsp + 8]
    add rsp,24
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_sync_all_ts(rdi = uint64_t *out_ns) -> rax (0 ok, -1 timeout, -22 inval)
; Emits BARRIER_AND_SYS on all GPUs, kicks all together, then polls all GPUs
; concurrently so out_ns[g] records each GPU's true monotonic completion time.
; ----------------------------------------------------------------------------
kfd_mgpu_sync_all_ts:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,8

    test rdi,rdi
    jz .ts_inval
    mov ecx,[g_n_gpus]
    cmp ecx,1
    jb .ts_inval
    cmp ecx,MGPU_MAX_GPUS
    ja .ts_inval
    mov r12,rdi                 ; out_ns

    xor ebx,ebx
.ts_emit_lp:
    cmp ebx,[g_n_gpus]
    jge .ts_kick
    mov qword [r12 + rbx*8],0
    mov eax,ebx
    shl eax,8
    lea rbp,[g_gpus]
    add rbp,rax

    mov rdx,[rbp + GpuCtx.va_sig]
    mov qword [rdx + AMD_SIG_VALUE],1

    mov r10,[rbp + GpuCtx.wptr_val]
    mov eax,r10d
    and eax,MGPU_AQL_RING_MASK
    shl rax,6
    mov r8,[rbp + GpuCtx.va_ring]
    add r8,rax

    mov word  [r8 + 0x02],0
    mov dword [r8 + 0x04],0
    mov qword [r8 + 0x08],0
    mov qword [r8 + 0x10],0
    mov qword [r8 + 0x18],0
    mov qword [r8 + 0x20],0
    mov qword [r8 + 0x28],0
    mov qword [r8 + 0x30],0
    mov qword [r8 + 0x38],rdx
    mov word  [r8 + 0x00],AQL_HDR_BARRIER_AND_SYS

    inc r10
    mov [rbp + GpuCtx.wptr_val],r10
    inc ebx
    jmp .ts_emit_lp

.ts_kick:
    call kfd_mgpu_kick_all
%ifdef CB_WTRACE
    PROF_HOST prof_host_begin, kp_n_wait
%endif
    call kfd_mgpu_now_ns
    mov r14,rax                 ; t_start_ns

    mov ecx,[g_n_gpus]
    mov r13d,1
    shl r13d,cl
    dec r13d                    ; rem_mask = (1 << n_gpus) - 1
    xor r15d,r15d               ; poll_ctr

.ts_poll:
    xor ebx,ebx
.ts_gpu_lp:
    cmp ebx,[g_n_gpus]
    jge .ts_chk_done
    bt r13d,ebx
    jnc .ts_next_g
    mov eax,ebx
    shl eax,8
    lea rbp,[g_gpus]
    add rbp,rax
    mov rdx,[rbp + GpuCtx.va_sig]
    cmp qword [rdx + AMD_SIG_VALUE],0
    jne .ts_next_g
    call kfd_mgpu_now_ns
    mov [r12 + rbx*8],rax
    mov dword [rbp + GpuCtx.queued_disps],0
    btr r13d,ebx
.ts_next_g:
    inc ebx
    jmp .ts_gpu_lp

.ts_chk_done:
    test r13d,r13d
    jz .ts_ok
    pause
    inc r15d
    test r15d,1023
    jnz .ts_poll
    call kfd_mgpu_now_ns
    sub rax,r14
    mov rcx,30000000000         ; 30s wall timeout
    cmp rax,rcx
    jb .ts_poll
    mov rax,-1
%ifdef CB_WTRACE
    PROF_HOST prof_host_end, kp_n_wait
%endif
    jmp .ts_ret

.ts_inval:
    mov rax,-22
    jmp .ts_ret

.ts_ok:
    lfence
    xor eax,eax
%ifdef CB_WTRACE
    PROF_HOST prof_host_end, kp_n_wait
%endif
.ts_ret:
    add rsp,8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_fini -> destroys all queues and closes fds
; ----------------------------------------------------------------------------
kfd_mgpu_fini:
%ifdef CB_WTRACE
    cmp dword [g_wtrace_on],0
    je .wt_fini_skip
    call kfd_mgpu_sync_all      ; ensure all GPU wave stores are host-visible before harvest
    test rax,rax
    jnz .wt_fini_fault_hold     ; idle hold after a GPU wait timeout: NO harvest, NO teardown, NO exit!
    push rbp
    mov rbp,rsp
    and rsp,-16
    call wtrace_fini
    mov rsp,rbp
    pop rbp
.wt_fini_skip:
%endif
    call prof_fini              ; no-op unless profiling is on
    push rbx
    push r12
    xor r12d,r12d
.lp:
    cmp r12d,[g_n_gpus]
    jge .close_kfd
    mov eax,r12d
    shl eax,8
    lea rbx,[g_gpus]
    add rbx,rax
    lea rdx,[m_ioc_buf]
    mov eax,[rbx + GpuCtx.queue_id]
    mov [rdx+0],eax
    mov edi,[g_fd_kfd]
    mov esi,AMDKFD_IOC_DESTROY_QUEUE
    mov eax,SYS_ioctl
    syscall
    mov edi,[rbx + GpuCtx.fd_drm]
    mov eax,SYS_close
    syscall
    inc r12d
    jmp .lp
.close_kfd:
    mov edi,[g_fd_kfd]
    mov eax,SYS_close
    syscall
    pop r12
    pop rbx
    ret
%ifdef CB_WTRACE
.wt_fini_fault_hold:
    push rbp
    mov rbp,rsp
    and rsp,-16
    call wtrace_fault_hold
    mov rsp,rbp
    pop rbp
    ret
%endif

; ----------------------------------------------------------------------------
; Profiler backend (gfx1250 KFD AQL). Only reached when PLASM_KPROF is set.
; ----------------------------------------------------------------------------

; kp_setup() -> allocates PROF_RING amd_signal_t per GPU, marks them
; AMD_SIGNAL_KIND_USER and attaches them to the portable core. Default: one ring
; per GPU in its own CPU-visible VRAM (CP signal writes stay on the device; GTT
; signals incur host-fabric barrier overhead). PLASM_KPROF_SIG=gtt (or VRAM alloc
; failure) uses one coherent GTT block instead. On failure profiling stays off.
kp_setup:
    push rbx
    push r12
    lea rsi,[kp_env_sig]
    call prof_getenv
    test rax,rax
    jz kp_setup_vram
    cmp byte [rax],'g'
    jne kp_setup_vram
kp_setup_gtt:
    mov eax,[g_n_gpus]
    shl rax,PROF_RING_LOG2 + 6
    mov r12,rax
    mov rdi,rax
    call kfd_mgpu_alloc_shared
    test rax,rax
    jz .out
    mov rbx,rax
    mov rdi,rax
    mov rcx,r12
    shr rcx,3
    xor eax,eax
    rep stosq
    mov rdi,rbx
    mov rcx,r12
    shr rcx,6
.kind_lp:
    mov qword [rdi + AMD_SIG_KIND],1
    add rdi,64
    dec rcx
    jnz .kind_lp
    sfence
    lea rdi,[kp_backend]
    mov [rdi + ProfBackend.sig_base],rbx
    mov eax,[g_n_gpus]
    mov [rdi + ProfBackend.n_queues],eax
    call prof_backend_attach
.out:
    pop r12
    pop rbx
    ret

; kp_setup_vram (tail of kp_setup; rbx, r12 pushed): one ring per GPU in its own
; CPU-visible VRAM, so the CP's signal writes stay on the device.
kp_setup_vram:
    xor r12d,r12d
.g_lp:
    cmp r12d,[g_n_gpus]
    jge .attach
    mov edi,r12d
    mov rsi,PROF_RING * 64
    mov edx,KFD_ALLOC_VRAM_PUBLIC
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz kp_setup_gtt                     ; fall back (earlier rings are left allocated)
    lea rcx,[kp_sig_bases]
    mov [rcx + r12*8],rax
    mov rdi,rax
    mov rbx,rax
    mov ecx,(PROF_RING * 64) / 8
    xor eax,eax
    rep stosq
    mov rdi,rbx
    mov ecx,PROF_RING
.k_lp:
    mov qword [rdi + AMD_SIG_KIND],1
    add rdi,64
    dec ecx
    jnz .k_lp
    inc r12d
    jmp .g_lp
.attach:
    sfence
    lea rdi,[kp_backend]
    lea rax,[kp_sig_bases]
    mov [rdi + ProfBackend.sig_bases],rax
    mov rax,[kp_sig_bases]
    mov [rdi + ProfBackend.sig_base],rax
    mov eax,[g_n_gpus]
    mov [rdi + ProfBackend.n_queues],eax
    call prof_backend_attach
.out:
    pop r12
    pop rbx
    ret

; kp_clock(edi = gpu, rsi = u64 out[4]) -> eax 0 ok
; AMDKFD_IOC_GET_CLOCK_COUNTERS: {gpu_clock_counter, cpu_clock_counter (raw ns),
; system_clock_counter (boottime ns), system_clock_freq}.
kp_clock:
    push rbx
    mov rbx,rsi
    lea rdx,[kp_clk_args]
    xor eax,eax
    mov [rdx + 0],rax
    mov [rdx + 8],rax
    mov [rdx + 16],rax
    mov [rdx + 24],rax
    mov [rdx + 32],rax
    mov eax,edi
    shl eax,8
    lea rcx,[g_gpus]
    mov eax,[rcx + rax + GpuCtx.gpu_id]
    mov [rdx + 32],eax
    mov edi,[g_fd_kfd]
    mov esi,AMDKFD_IOC_GET_CLOCK_COUNTERS
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .err
    lea rdx,[kp_clk_args]
    mov rax,[rdx + 0]
    mov [rbx + 0],rax
    mov rax,[rdx + 8]
    mov [rbx + 8],rax
    mov rax,[rdx + 16]
    mov [rbx + 16],rax
    mov rax,[rdx + 24]
    mov [rbx + 24],rax
    xor eax,eax
    pop rbx
    ret
.err:
    mov eax,-1
    pop rbx
    ret

; Portable profiler core (hardware independent)
%include "plasm_prof.asm"

%ifdef CB_WTRACE
; Align-safe, register-preserving trampolines for C wtrace hooks
wtrace_asm_prof_host_begin:
    pushfq
    push rax
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    push rbp
    mov rbp,rsp
    and rsp,-16
    call wtrace_host_begin
    mov rsp,rbp
    pop rbp
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rax
    popfq
    ret

wtrace_asm_prof_host_end:
    pushfq
    push rax
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    push rbp
    mov rbp,rsp
    and rsp,-16
    call wtrace_host_end
    mov rsp,rbp
    pop rbp
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rax
    popfq
    ret

wtrace_asm_prof_host_mark:
    pushfq
    push rax
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    push rbp
    mov rbp,rsp
    and rsp,-16
    call wtrace_host_mark
    mov rsp,rbp
    pop rbp
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rax
    popfq
    ret

wtrace_asm_register_kernel:
    pushfq
    push rax
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    push rbp
    mov rbp,rsp
    and rsp,-16
    call wtrace_register_kernel
    mov rsp,rbp
    pop rbp
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rax
    popfq
    ret

wtrace_asm_register_ka_range:
    pushfq
    push rax
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    push rbp
    mov rbp,rsp
    and rsp,-16
    call wtrace_register_ka_range
    mov rsp,rbp
    pop rbp
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rax
    popfq
    ret

wtrace_asm_step_boundary:
    pushfq
    push rax
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    push rbp
    mov rbp,rsp
    and rsp,-16
    call wtrace_step_boundary
    mov rsp,rbp
    pop rbp
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rax
    popfq
    ret
%endif
