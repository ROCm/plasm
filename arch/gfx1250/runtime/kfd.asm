; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; arch/gfx1250/runtime/kfd.asm - Pure x86-64 NASM Zero-Libc /dev/kfd Direct PM4 Driver
;
; Zero ROCm, zero libhsa, zero libc, zero C code.
; Talks directly to /dev/kfd + /dev/dri/renderD128 via raw Linux syscalls
; for gfx1250-strict, 256 CUs, Wave32 Direct PM4
; compute dispatch (KFD_QUEUE_TYPE_COMPUTE = 0).
;
; Direct PM4 requires zero static and requested LDS. Invalid launches
; return -1 and fail the batch.
; Exports (exact ABI preserved):
; kfd_init -> rax (0 on success, <0 negative stage code on error)
; kfd_alloc(rdi = size, rsi = flags) -> rax = va (0 on fail), rdx = handle
; kfd_enqueue(rdi = kernel_desc_va, rsi = kernarg_va,
; edx = grid_x, ecx = block_x, r8d = lds_bytes, r9d = barrier_flag)
; kfd_kick -> void
; kfd_sync -> rax (0 ok, -1 timeout)
; kfd_dispatch(rdi = kernel_desc_va, rsi = kernarg_va,
; edx = grid_x, ecx = block_x, r8d = lds_bytes) -> rax (0 ok, -1 timeout)
; kfd_fini -> void
; kfd_print_str(rdi = zstr) -> void
; kfd_print_hex64(rdi = val) -> void
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"

%ifndef KFD_RING_SIZE
%define KFD_RING_SIZE       0x80000             ; 512 KiB = 131,072 dwords
%endif
%if (KFD_RING_SIZE & (KFD_RING_SIZE - 1)) != 0 || KFD_RING_SIZE < 0x1000 || KFD_RING_SIZE > 0x100000
%error "KFD_RING_SIZE must be a power of two from 4 KiB to 1 MiB"
%endif
%define KFD_RING_CHUNK      64
%define KFD_RING_RESERVE    (2 * KFD_RING_CHUNK)
%define KFD_RING_DWORDS     (KFD_RING_SIZE / 4) ; 131,072 dwords
%define KFD_RING_MASK_DW    (KFD_RING_DWORDS - 1)
%define KFD_EOP_SIZE        4096                ; 4 KiB EOP (exact BO == arg match)
%define KFD_CWSR_DEF_SZ     29388800            ; gfx1250 DPX default per-XCC CWSR
%define KFD_CTL_DEF_SZ      28672               ; gfx1250 DPX default ctl_stack_size

section .rodata
p_kfd:          db '/dev/kfd',0
p_gpu_id:       db '/sys/class/kfd/kfd/topology/nodes/2/gpu_id',0
p_props:        db '/sys/class/kfd/kfd/topology/nodes/2/properties',0
p_render_pfx:   db '/dev/dri/renderD',0
k_cwsr_sz:      db 'cwsr_size ',0
k_ctl_sz:       db 'ctl_stack_size ',0
k_num_xcc:      db 'num_xcc ',0
k_drm_minor:    db 'drm_render_minor ',0
k_simd_cnt:     db 'simd_count ',0
k_simd_per_cu:  db 'simd_per_cu ',0

section .bss
alignb 16
fd_kfd:         resd 1
fd_drm:         resd 1
gpu_id:         resd 1
queue_id:       resd 1
cwsr_size_val:  resd 1
ctl_stack_val:  resd 1
num_xcc_val:    resd 1
drm_minor_val:  resd 1
simd_cnt_val:   resd 1
simd_pcu_val:   resd 1
cwsr_alloc_sz:  resq 1
gpuvm_base:     resq 1
va_cursor:      resq 1
va_ring:        resq 1
va_eop:         resq 1
va_ptrs:        resq 1
va_sig:         resq 1
va_cwsr:        resq 1
doorbell_ptr:   resq 1
ring_floor:     resq 1          ; position certified by the last completed fence
wptr_val:       resq 1          ; monotonic 64-bit dword write pointer
fence_seq:      resq 1          ; monotonic 64-bit RELEASE_MEM fence counter
last_desc_va:   resq 1          ; SH reg cache: last kernel descriptor VA
batch_err:      resd 1          ; lost submission, cleared only after reporting a drained failure
ring_stalled:   resd 1          ; timed-out fence still outstanding
last_lds_bytes: resd 1          ; SH reg cache: last dynamic LDS bytes
last_block_x:   resd 1          ; SH reg cache: last COMPUTE_NUM_THREAD_X
queued_disps:   resd 1          ; dispatches queued since last kfd_sync
_pad0:          resd 1

h_ring:         resq 1
h_eop:          resq 1
h_ptrs:         resq 1
h_sig:          resq 1
h_cwsr:         resq 1

alignb 16
sysfs_buf:      resb 2048
render_path:    resb 32
ioc_buf:        resb 128
hex_buf:        resb 32
last_fixed_lds: resd 1          ; validated static bytes for last_desc_va

section .text
; Forget the host register cache after quiescence, before descriptor
; address reuse. This does not wait for the GPU or flush device caches.
global kfd_pgm_cache_reset
kfd_pgm_cache_reset:
    mov qword [last_desc_va],0
    mov dword [last_lds_bytes],0xFFFFFFFF
    mov dword [last_block_x],0
    ret

global kfd_init
global kfd_alloc
global kfd_dispatch
global kfd_enqueue
global kfd_kick
global kfd_sync
global kfd_fini
global kfd_print_str
global kfd_print_hex64

; ----------------------------------------------------------------------------
; Minimal zero-libc print helpers
; ----------------------------------------------------------------------------
kfd_print_str:
    push rdi
    xor edx,edx
.len:
    cmp byte [rdi+rdx],0
    je .go
    inc edx
    jmp .len
.go:
    mov rsi,rdi
    mov edi,1
    mov eax,SYS_write
    syscall
    pop rdi
    ret

kfd_print_hex64:
    lea rsi,[hex_buf]
    mov ecx,16
.lp:
    rol rdi,4
    mov eax,edi
    and eax,15
    add al,'0'
    cmp al,'9'
    jbe .st
    add al,('a' - '0' - 10)
.st:
    mov [rsi],al
    inc rsi
    dec ecx
    jnz .lp
    mov byte [rsi],0
    lea rdi,[hex_buf]
    jmp kfd_print_str

; parse_u32(rdi = ascii) -> eax
parse_u32:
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

; parse_prop_u32(rdi = props_buf, rsi = key_with_space_zstr) -> eax (0 if not found)
parse_prop_u32:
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
    call parse_u32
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

; fmt_render_path(rdi = dst_buf, esi = drm_minor)
fmt_render_path:
    push rbx
    lea rcx,[p_render_pfx]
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

; ----------------------------------------------------------------------------
; Internal: kfd_alloc_at(rdi=va, rsi=size, edx=flags, rcx=&handle, r8d=do_mmap)
; Returns rax = 0 on success, <0 on error
; ----------------------------------------------------------------------------
kfd_alloc_at:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12,rdi                 ; va
    mov r13,rsi                 ; size
    mov r14d,edx                ; flags
    mov r15,rcx                 ; &handle
    mov ebx,r8d                 ; do_mmap_cpu

    ; Zero ioc_buf
    lea rdi,[ioc_buf]
    xor eax,eax
    mov ecx,16
    rep stosq

    lea rdx,[ioc_buf]
    mov [rdx+0],r12             ; va_addr
    mov [rdx+8],r13             ; size
    mov eax,[gpu_id]
    mov [rdx+32],eax            ; gpu_id
    mov [rdx+36],r14d           ; flags

    mov edi,[fd_kfd]
    mov esi,AMDKFD_IOC_ALLOC_MEMORY_OF_GPU
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .err

    lea rdx,[ioc_buf]
    mov rax,[rdx+16]            ; handle
    mov [r15],rax
    mov r9,[rdx+24]             ; mmap_offset

    test ebx,ebx
    jz .map_gpu
    mov rdi,r12                 ; addr = va
    mov rsi,r13                 ; length = size
    mov edx,PROT_READ | PROT_WRITE
    mov r10d,MAP_SHARED | MAP_FIXED
    mov r8d,[fd_drm]
    mov eax,SYS_mmap
    syscall
    cmp rax,r12
    jne .mmap_err

.map_gpu:
    lea rdx,[ioc_buf]
    mov rax,[r15]
    mov [rdx+0],rax             ; handle
    lea rax,[gpu_id]
    mov [rdx+8],rax             ; device_ids_array_ptr
    mov dword [rdx+16],1        ; n_devices
    mov dword [rdx+20],0        ; n_success

    mov edi,[fd_kfd]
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
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_init -> rax (0 on success, negative stage code on failure)
; ----------------------------------------------------------------------------
kfd_init:
    push rbx
    push r12
    push r13

    ; 1. Read gpu_id from sysfs
    mov edi,AT_FDCWD
    lea rsi,[p_gpu_id]
    mov edx,O_RDONLY
    xor r10d,r10d
    mov eax,SYS_openat
    syscall
    test rax,rax
    js .e1
    mov r12,rax
    mov rdi,r12
    lea rsi,[sysfs_buf]
    mov edx,63
    mov eax,SYS_read
    syscall
    test rax,rax
    jle .e1
    mov byte [sysfs_buf+rax],0
    mov rdi,r12
    mov eax,SYS_close
    syscall
    lea rdi,[sysfs_buf]
    call parse_u32
    mov [gpu_id],eax

    ; 1b. Read topology properties (drm_render_minor, cwsr_size, ctl_stack_size, num_xcc, simd_count, simd_per_cu)
    mov dword [drm_minor_val],128
    mov dword [cwsr_size_val],KFD_CWSR_DEF_SZ
    mov dword [ctl_stack_val],KFD_CTL_DEF_SZ
    mov dword [num_xcc_val],1
    mov dword [simd_cnt_val],384
    mov dword [simd_pcu_val],4

    mov edi,AT_FDCWD
    lea rsi,[p_props]
    mov edx,O_RDONLY
    xor r10d,r10d
    mov eax,SYS_openat
    syscall
    test rax,rax
    js .props_done
    mov r12,rax
    mov rdi,r12
    lea rsi,[sysfs_buf]
    mov edx,2047
    mov eax,SYS_read
    syscall
    test rax,rax
    jle .props_close
    mov byte [sysfs_buf+rax],0
    lea rdi,[sysfs_buf]
    lea rsi,[k_drm_minor]
    call parse_prop_u32
    test eax,eax
    jz .p_cwsr
    mov [drm_minor_val],eax
.p_cwsr:
    lea rdi,[sysfs_buf]
    lea rsi,[k_cwsr_sz]
    call parse_prop_u32
    test eax,eax
    jz .p_ctl
    mov [cwsr_size_val],eax
.p_ctl:
    lea rdi,[sysfs_buf]
    lea rsi,[k_ctl_sz]
    call parse_prop_u32
    test eax,eax
    jz .p_xcc
    mov [ctl_stack_val],eax
.p_xcc:
    lea rdi,[sysfs_buf]
    lea rsi,[k_num_xcc]
    call parse_prop_u32
    test eax,eax
    jz .p_simd
    mov [num_xcc_val],eax
.p_simd:
    lea rdi,[sysfs_buf]
    lea rsi,[k_simd_cnt]
    call parse_prop_u32
    test eax,eax
    jz .p_spcu
    mov [simd_cnt_val],eax
.p_spcu:
    lea rdi,[sysfs_buf]
    lea rsi,[k_simd_per_cu]
    call parse_prop_u32
    test eax,eax
    jz .props_close
    mov [simd_pcu_val],eax
.props_close:
    mov rdi,r12
    mov eax,SYS_close
    syscall
.props_done:
    ; Exact amdgpu 7.2.4 kfd_queue_acquire_buffers CWSR BO size:
    ; cu_per_xcc = (simd_count / simd_per_cu) / num_xcc
    ; debug_mem = ALIGN(cu_per_xcc * 64 * 32, 64) [gfx1250: 64 waves/CU]
    ; cwsr_alloc_sz = ALIGN((cwsr_size + debug_mem) * num_xcc, 4096)
    mov eax,[simd_cnt_val]
    xor edx,edx
    div dword [simd_pcu_val]    ; total CUs
    xor edx,edx
    div dword [num_xcc_val]     ; cu_per_xcc
    shl eax,11                  ; * 2048 (= 64 waves/CU * 32 bytes/wave, already 64B aligned)
    add eax,[cwsr_size_val]
    mov ecx,[num_xcc_val]
    imul rax,rcx
    add rax,4095
    and rax,-4096
    mov [cwsr_alloc_sz],rax

    ; 2. Open /dev/kfd
    mov edi,AT_FDCWD
    lea rsi,[p_kfd]
    mov edx,O_RDWR | O_CLOEXEC
    xor r10d,r10d
    mov eax,SYS_openat
    syscall
    test rax,rax
    js .e2
    mov [fd_kfd],eax

    ; 3. Open /dev/dri/renderD<drm_render_minor>
    lea rdi,[render_path]
    mov esi,[drm_minor_val]
    call fmt_render_path
    mov edi,AT_FDCWD
    lea rsi,[render_path]
    mov edx,O_RDWR | O_CLOEXEC
    xor r10d,r10d
    mov eax,SYS_openat
    syscall
    test rax,rax
    js .e3
    mov [fd_drm],eax

    ; 4. AMDKFD_IOC_ACQUIRE_VM
    lea rdx,[ioc_buf]
    mov eax,[fd_drm]
    mov [rdx+0],eax
    mov eax,[gpu_id]
    mov [rdx+4],eax
    mov edi,[fd_kfd]
    mov esi,AMDKFD_IOC_ACQUIRE_VM
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .e4

    ; 5. Assign fixed internal VAs inside GPUVM aperture
    mov rax,0x0000001000000000
    mov [gpuvm_base],rax
    mov [va_ring],rax           ; +0x00000000 : 64 KiB AQL ring
    add rax,0x00100000
    mov [va_eop],rax            ; +0x00100000 : 4 KiB EOP in VRAM
    add rax,0x00100000
    mov [va_ptrs],rax           ; +0x00200000 : 4 KiB dedicated wptr/rptr BO
    add rax,0x00100000
    mov [va_sig],rax            ; +0x00300000 : 4 KiB completion signal BO
    add rax,0x00100000
    mov [va_cwsr],rax           ; +0x00400000 : CWSR buffer (num_xcc * per-XCC CWSR)
    add rax,0x20000000
    mov [va_cursor],rax         ; +0x20400000 : user bump allocator base

    ; 6. Allocate PM4 ring (512 KiB, executable coherent GTT)
    mov rdi,[va_ring]
    mov rsi,KFD_RING_SIZE
    mov edx,KFD_ALLOC_GTT_EXEC
    lea rcx,[h_ring]
    mov r8d,1
    call kfd_alloc_at
    test rax,rax
    js .e6

    ; 7. Allocate 64 KiB EOP buffer in VRAM (covers multi-XCC)
    mov rdi,[va_eop]
    mov rsi,KFD_EOP_SIZE
    mov edx,KFD_MEM_VRAM | KFD_MEM_WRITABLE | KFD_MEM_EXECUTABLE | KFD_MEM_NO_SUBSTITUTE
    lea rcx,[h_eop]
    xor r8d,r8d
    call kfd_alloc_at
    test rax,rax
    js .e7

    ; 8. Allocate dedicated 4 KiB wptr/rptr page
    mov rdi,[va_ptrs]
    mov rsi,4096
    mov edx,KFD_ALLOC_GTT_EXEC
    lea rcx,[h_ptrs]
    mov r8d,1
    call kfd_alloc_at
    test rax,rax
    js .e8

    ; 8b. Allocate 4 KiB completion signal page
    mov rdi,[va_sig]
    mov rsi,4096
    mov edx,KFD_ALLOC_GTT_EXEC
    lea rcx,[h_sig]
    mov r8d,1
    call kfd_alloc_at
    test rax,rax
    js .e8

    ; 9. Allocate CWSR buffer (sized for num_xcc * (cwsr_size + debug_mem))
    mov rdi,[va_cwsr]
    mov rsi,[cwsr_alloc_sz]
    mov edx,KFD_MEM_GTT | KFD_MEM_WRITABLE | KFD_MEM_PUBLIC | KFD_MEM_COHERENT
    lea rcx,[h_cwsr]
    xor r8d,r8d
    call kfd_alloc_at
    test rax,rax
    js .e9

    ; Zero ring, ptrs, and completion fence page; reset PM4 queue state
    mov rdi,[va_ring]
    xor eax,eax
    mov ecx,KFD_RING_SIZE / 8
    rep stosq
    mov rdi,[va_ptrs]
    mov ecx,4096 / 8
    rep stosq
    mov rdi,[va_sig]
    mov ecx,4096 / 8
    rep stosq
    mov qword [ring_floor],0
    mov dword [batch_err],0
    mov dword [ring_stalled],0
    mov qword [wptr_val],0
    mov qword [fence_seq],0
    mov qword [last_desc_va],0
    mov dword [last_lds_bytes],0xFFFFFFFF
    mov dword [last_block_x],0
    mov dword [queued_disps],0

    ; 10. Create Direct PM4 compute queue (KFD_QUEUE_TYPE_COMPUTE = 0)
    lea rdi,[ioc_buf]
    xor eax,eax
    mov ecx,16
    rep stosq

    lea rdx,[ioc_buf]
    mov rax,[va_ring]
    mov [rdx+0],rax             ; ring_base_address
    mov rax,[va_ptrs]
    mov [rdx+8],rax             ; write_pointer_address
    add rax,0x40
    mov [rdx+16],rax            ; read_pointer_address
    mov dword [rdx+32],KFD_RING_SIZE
    mov eax,[gpu_id]
    mov [rdx+36],eax
    mov dword [rdx+40],KFD_QUEUE_TYPE_COMPUTE
    mov dword [rdx+44],100
    mov dword [rdx+48],7
    mov rax,[va_eop]
    mov [rdx+56],rax
    mov qword [rdx+64],KFD_EOP_SIZE
    mov rax,[va_cwsr]
    mov [rdx+72],rax
    mov eax,[cwsr_size_val]
    mov [rdx+80],eax
    mov eax,[ctl_stack_val]
    mov [rdx+84],eax

    mov edi,[fd_kfd]
    mov esi,AMDKFD_IOC_CREATE_QUEUE
    mov eax,SYS_ioctl
    syscall
    test rax,rax
    js .e10

    mov eax,[ioc_buf+52]
    mov [queue_id],eax

    ; 11. Map BAR2 hardware doorbell page
    mov r12,[ioc_buf+24]
    mov r9,r12
    and r9,-4096
    and r12,4095

    xor edi,edi
    mov rsi,8192
    mov edx,PROT_READ | PROT_WRITE
    mov r10d,MAP_SHARED
    mov r8d,[fd_kfd]
    mov eax,SYS_mmap
    syscall
    test rax,rax
    js .e11
    add rax,r12
    mov [doorbell_ptr],rax

    ; 12. Emit invariant GFX12 SH compute registers ONCE at init
    ; (SH_COMPUTE_PGM_RSRC3=0x10, TMPRING_SIZE=0, RESTART_X/Y/Z=0,
    ; RESOURCE_LIMITS=0, START_X/Y/Z=0, NUM_THREAD_Y/Z=1,1, PARTIAL=0)
    mov rbx,[va_ring]
    mov dword [rbx+ 0*4], 0xC0017602
    mov dword [rbx+ 1*4], SH_COMPUTE_PGM_RSRC3
    mov dword [rbx+ 2*4], 0x00000010

    mov dword [rbx+ 3*4], 0xC0017602
    mov dword [rbx+ 4*4], SH_COMPUTE_TMPRING_SIZE
    mov dword [rbx+ 5*4], 0

    mov dword [rbx+ 6*4], 0xC0037602
    mov dword [rbx+ 7*4], SH_COMPUTE_RESTART_X
    mov dword [rbx+ 8*4], 0
    mov dword [rbx+ 9*4], 0
    mov dword [rbx+10*4], 0

    mov dword [rbx+11*4], 0xC0017602
    mov dword [rbx+12*4], SH_COMPUTE_RESOURCE_LIMITS
    mov dword [rbx+13*4], 0

    mov dword [rbx+14*4], 0xC0087602
    mov dword [rbx+15*4], SH_COMPUTE_START_X
    mov dword [rbx+16*4], 0
    mov dword [rbx+17*4], 0
    mov dword [rbx+18*4], 0
    mov dword [rbx+19*4], 0
    mov dword [rbx+20*4], 1
    mov dword [rbx+21*4], 1
    mov dword [rbx+22*4], 0
    mov dword [rbx+23*4], 0

    mov dword [rbx+24*4], PM4_ACQUIRE_MEM_HDR
    mov dword [rbx+25*4], 0
    mov dword [rbx+26*4], 0xFFFFFFFF
    mov dword [rbx+27*4], 0x00FFFFFF
    mov dword [rbx+28*4], 0
    mov dword [rbx+29*4], 0
    mov dword [rbx+30*4], 10
    mov dword [rbx+31*4], PM4_GCR_SYS_GFX12

    mov qword [wptr_val], 32
    sfence

    xor eax,eax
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
      jmp .ret
.e12: mov rax,-12
.ret:
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_alloc(rdi = size, rsi = flags) -> rax = va (0 on fail), rdx = handle
; ----------------------------------------------------------------------------
kfd_alloc:
    push rbx
    push r12
    push r13
    sub rsp,16                  ; [rsp+0] = handle out

    ; Page-align size up to 4096 bytes
    add rdi,4095
    and rdi,-4096
    mov r12,rdi                 ; aligned size
    mov r13d,esi                ; flags

    ; Bump VA cursor (64 KiB aligned)
    mov rbx,[va_cursor]
    mov rax,r12
    add rax,0xFFFF
    and rax,-0x10000
    add rax,rbx
    mov [va_cursor],rax

    ; do_mmap_cpu = 1 if (flags & KFD_MEM_PUBLIC)
    xor r8d,r8d
    test r13d,KFD_MEM_PUBLIC
    jz .no_cpu
    mov r8d,1
.no_cpu:
    mov rdi,rbx                 ; va
    mov rsi,r12                 ; size
    mov edx,r13d                ; flags
    lea rcx,[rsp]               ; &handle
    call kfd_alloc_at
    test rax,rax
    js .fail

    mov rax,rbx                 ; return va
    mov rdx,[rsp]               ; return handle
    jmp .out
.fail:
    xor eax,eax
    xor edx,edx
.out:
    add rsp,16
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_dispatch(rdi = kernel_desc_va, rsi = kernarg_va,
; edx = grid_x, ecx = block_x, r8d = lds_bytes) -> rax (0 ok, -1 timeout)
; Blocking single-kernel dispatch with full SYS cache acquire + RELEASE_MEM.
; ----------------------------------------------------------------------------
kfd_dispatch:
    sub rsp,8
    mov r9d,2
    call kfd_enqueue
    add rsp,8
    jmp kfd_sync

; Charge wrap and one whole group before touching the ring, as in gfx1201.
; edx = reserve, rbx = output pointer, r10 = monotone start, rax = 0 or -1.
kfd_ring_take:
    mov r10,[wptr_val]
    mov eax,r10d
    and eax,KFD_RING_MASK_DW            ; position in the ring
    xor r11d,r11d                       ; dwords of padding to the ring end
    cmp eax,(KFD_RING_DWORDS - KFD_RING_CHUNK)
    jbe .sized
    mov r11d,KFD_RING_DWORDS
    sub r11d,eax
.sized:
    mov edx,edx
    lea rdx,[rdx + r11 + KFD_RING_CHUNK]
    cmp r10,[ring_floor]
    jb .full
    add rdx,r10
    jc .full
    sub rdx,[ring_floor]                ; dwords in use once the group is written, plus the reserve
    cmp rdx,KFD_RING_DWORDS - 1
    ja .full
    mov rbx,[va_ring]
    test r11d,r11d
    jz .place
    lea rdx,[rbx + rax*4]
    add r10,r11
.pad:
    mov dword [rdx],PM4_NOP_1DW
    add rdx,4
    dec r11d
    jnz .pad
    xor eax,eax                         ; the group starts at the first dword of the ring
.place:
    lea rbx,[rbx + rax*4]
    xor eax,eax
    ret
.full:
    mov rax,-1
    ret

; One bounded reclaim attempt. Preserve the dispatch arguments across sync.
kfd_ring_submit:
    cmp dword [batch_err],0
    jne .failed
    mov edx,KFD_RING_RESERVE
    sub rsp,8
    call kfd_ring_take
    add rsp,8
    test rax,rax
    jz .out
    push rdi
    push rsi
    push rcx
    push r8
    push r9
    call kfd_sync
    pop r9
    pop r8
    pop rcx
    pop rsi
    pop rdi
    test rax,rax
    jnz .failed
    mov edx,KFD_RING_RESERVE
    jmp kfd_ring_take
.failed:
    mov rax,-1
.out:
    ret

; ----------------------------------------------------------------------------
; kfd_enqueue(rdi = kernel_desc_va, rsi = kernarg_va,
; edx = grid_x, ecx = block_x, r8d = lds_bytes, r9d = barrier_flag)
; Direct PM4 compute dispatch into 512 KiB ring with SH register caching.
; Until the hardware LDS granule is qualified, fixed and requested bytes
; must both be zero. AQL has its own byte-counted group segment field.
; barrier_flag:
; 0 = NOBAR (zero flush/acquire)
; 1 = BAR (CS_PARTIAL_FLUSH + ACQUIRE_MEM GLV|GLK|LOWER_WB)
; 2 = SYS (ACQUIRE_MEM +GL2_WB|GL2_INV|GLI_INV; also used on queued_disps==0)
; Preserves rbx, rbp, r12..r15.
; ----------------------------------------------------------------------------
kfd_enqueue:
    push rbx
    push rbp
    push r12

    ; Direct PM4 accepts only complete Wave32 groups. Validate before
    ; padding, profiler writes or changes to the register cache.
    lea eax,[rcx-1]
    cmp eax,1023
    ja .invalid
    test ecx,31
    jnz .invalid
    test edx,edx
    jz .invalid
    ; A descriptor is immutable while its program key is cached. Reuse
    ; the validated static LDS size without reading the descriptor on a hit.
    test rdi,rdi
    jz .invalid
    mov eax,[last_fixed_lds]
    cmp rdi,[last_desc_va]
    je .fixed_ready
    mov eax,[rdi]
.fixed_ready:
    test eax,eax
    jnz .invalid
    test r8d,r8d
    jnz .invalid
    mov eax,edx
    xor edx,edx
    div ecx
    test edx,edx
    jnz .invalid
    mov r12d,eax                ; exact number of groups

    call kfd_ring_submit
    test rax,rax
    jnz .invalid
    xor ebp,ebp                 ; ebp = dwords emitted

    ; Barrier / Acquire logic
    cmp dword [queued_disps],0
    je .emit_sys_acq
    cmp r9d,2
    je .emit_sys_bar_acq
    test r9d,r9d
    jz .no_bar

    ; barrier_flag == 1: CS_PARTIAL_FLUSH + ACQUIRE_MEM(BAR)
    mov dword [rbx + rbp*4 + 0], PM4_EVENT_WRITE_CS_FLUSH
    mov dword [rbx + rbp*4 + 4], PM4_CS_PARTIAL_FLUSH_OFFLD
    add ebp,2
    mov eax,PM4_GCR_BAR_GFX12
    jmp .emit_acq_common

.emit_sys_bar_acq:
    ; barrier_flag == 2 mid-batch: CS_PARTIAL_FLUSH + ACQUIRE_MEM(SYS)
    mov dword [rbx + rbp*4 + 0], PM4_EVENT_WRITE_CS_FLUSH
    mov dword [rbx + rbp*4 + 4], PM4_CS_PARTIAL_FLUSH_OFFLD
    add ebp,2
.emit_sys_acq:
    mov eax,PM4_GCR_SYS_GFX12
.emit_acq_common:
    mov dword [rbx + rbp*4 +  0], PM4_ACQUIRE_MEM_HDR
    mov dword [rbx + rbp*4 +  4], 0
    mov dword [rbx + rbp*4 +  8], 0xFFFFFFFF
    mov dword [rbx + rbp*4 + 12], 0x00FFFFFF
    mov dword [rbx + rbp*4 + 16], 0
    mov dword [rbx + rbp*4 + 20], 0
    mov dword [rbx + rbp*4 + 24], 10
    mov dword [rbx + rbp*4 + 28], eax
    add ebp,8

.no_bar:
    ; SH register cache: COMPUTE_PGM_LO/HI + RSRC1/2
    cmp rdi,[last_desc_va]
    jne .emit_pgm
    cmp r8d,[last_lds_bytes]
    je .same_pgm
.emit_pgm:
    mov dword [last_fixed_lds],0
    mov [last_desc_va],rdi
    mov [last_lds_bytes],r8d

    ; code_va = rdi + [rdi + 0x10] (kernel_code_entry_byte_offset)
    mov rax,[rdi + 0x10]
    add rax,rdi
    shr rax,8
    mov dword [rbx + rbp*4 +  0], 0xC0027602
    mov dword [rbx + rbp*4 +  4], SH_COMPUTE_PGM_LO
    mov dword [rbx + rbp*4 +  8], eax
    shr rax,32
    mov dword [rbx + rbp*4 + 12], eax
    add ebp,4

    ; Replace any stale LDS field with zero and preserve all other bits.
    mov r11d,[rdi + 0x34]       ; compute_pgm_rsrc2
    and r11d,~(0x1FF << 15)
    mov eax,[rdi + 0x30]        ; compute_pgm_rsrc1
    mov dword [rbx + rbp*4 +  0], 0xC0027602
    mov dword [rbx + rbp*4 +  4], SH_COMPUTE_PGM_RSRC1
    mov dword [rbx + rbp*4 +  8], eax
    mov dword [rbx + rbp*4 + 12], r11d
    add ebp,4

.same_pgm:
    ; COMPUTE_USER_DATA_0/1 = kernarg_va (rsi)
    mov dword [rbx + rbp*4 +  0], 0xC0027602
    mov dword [rbx + rbp*4 +  4], SH_COMPUTE_USER_DATA_0
    mov dword [rbx + rbp*4 +  8], esi
    mov rax,rsi
    shr rax,32
    mov dword [rbx + rbp*4 + 12], eax
    add ebp,4

    ; SH register cache: COMPUTE_NUM_THREAD_X = block_x (ecx)
    cmp ecx,[last_block_x]
    je .same_bx
    mov [last_block_x],ecx
    mov dword [rbx + rbp*4 + 0], 0xC0017602
    mov dword [rbx + rbp*4 + 4], SH_COMPUTE_NUM_THREAD_X
    mov dword [rbx + rbp*4 + 8], ecx
    add ebp,3

.same_bx:
    ; DISPATCH_DIRECT(num_wg = grid_x / block_x, 1, 1, Wave32)
    mov eax,r12d
    mov dword [rbx + rbp*4 +  0], PM4_DISPATCH_DIRECT_SC
    mov dword [rbx + rbp*4 +  4], eax
    mov dword [rbx + rbp*4 +  8], 1
    mov dword [rbx + rbp*4 + 12], 1
    mov dword [rbx + rbp*4 + 16], PM4_DISPATCH_INIT_WAVE32
    add ebp,5

    add r10,rbp
    mov [wptr_val],r10
    mov eax,[queued_disps]
    inc eax
    mov [queued_disps],eax
    ; Auto-kick GPU at dispatch #16 and every 64 dispatches thereafter, so the GPU starts on
    ; the queued packets while the CPU is still writing the rest of the verify.
    test eax,63
    jz .auto_kick
    cmp eax,16
    jne .no_kick
.auto_kick:
    sfence
    mov rax,[va_ptrs]
    mov [rax],r10
    sfence
    mov rax,[doorbell_ptr]
    mov [rax],r10
    sfence
.no_kick:
    xor eax,eax
    jmp .out
.invalid:
    mov dword [batch_err],1
    mov rax,-1
.out:
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_kick -> void
; Publishes wptr_val (dwords) and rings BAR2 doorbell without waiting.
; ----------------------------------------------------------------------------
kfd_kick:
    mov r10,[wptr_val]
    sfence
    mov rax,[va_ptrs]
    mov [rax],r10
    sfence
    mov rax,[doorbell_ptr]
    mov [rax],r10
    sfence
    ret

; ----------------------------------------------------------------------------
; kfd_sync -> rax (0 ok, -1 timeout)
; Appends CS_PARTIAL_FLUSH + RELEASE_MEM (64-bit monotonic fence_seq write to
; va_sig in coherent GTT), publishes wptr & rings BAR2 doorbell, spins until
; [va_sig] >= fence_seq, and resets queued_disps = 0.
; ----------------------------------------------------------------------------
kfd_sync:
    push rbx
    push r12
    sub rsp,8

    ; Never issue a second fence over an unresolved timeout.
    cmp dword [ring_stalled],0
    je .reserve
    mov rbx,[va_sig]
    mov r12,[fence_seq]
    cmp [rbx],r12
    jae .done
    jmp .failed
.reserve:
    xor edx,edx
    call kfd_ring_take
    test rax,rax
    jnz .failed
    mov r12,[fence_seq]
    inc r12
    mov [fence_seq],r12

    ; CS_PARTIAL_FLUSH | OFFLOAD_ENABLE (2 dw)
    mov dword [rbx + 0*4], PM4_EVENT_WRITE_CS_FLUSH
    mov dword [rbx + 1*4], PM4_CS_PARTIAL_FLUSH_OFFLD

    ; RELEASE_MEM (8 dw): EOP_TS + GL2_WB|GL2_INV + 64-bit immediate write to va_sig
    mov dword [rbx + 2*4], PM4_RELEASE_MEM_HDR
    mov dword [rbx + 3*4], PM4_RELEASE_MEM_DW1
    mov dword [rbx + 4*4], PM4_RELEASE_MEM_DW2
    mov rax,[va_sig]
    mov dword [rbx + 5*4], eax
    shr rax,32
    mov dword [rbx + 6*4], eax
    mov dword [rbx + 7*4], r12d
    mov rax,r12
    shr rax,32
    mov dword [rbx + 8*4], eax
    mov dword [rbx + 9*4], 0

    add r10,10
    mov [wptr_val],r10
    sfence
    mov rax,[va_ptrs]
    mov [rax],r10
    sfence
    mov rax,[doorbell_ptr]
    mov [rax],r10
    sfence

    mov rbx,[va_sig]
    mov rcx,500000000
.wait:
    cmp qword [rbx],r12
    jae .done
    test ecx,0xFFFFF
    jnz .no_reknock
    mov rax,[doorbell_ptr]
    mov [rax],r10
    sfence
.no_reknock:
    pause
    dec rcx
    jnz .wait
    ; Debug: print rptr, wptr, cur_sig, exp_seq on timeout
    mov rax,[va_ptrs]
    mov rdi,[rax+0x40]
    call kfd_print_hex64
    mov rdi,[wptr_val]
    call kfd_print_hex64
    mov rdi,[rbx]
    call kfd_print_hex64
    mov rdi,r12
    call kfd_print_hex64
    mov dword [ring_stalled],1
.failed:
    mov dword [batch_err],1
    mov rax,-1
    jmp .ret
.done:
    lfence
    mov dword [queued_disps],0
    mov rax,[wptr_val]
    mov [ring_floor],rax
    mov dword [ring_stalled],0
    mov eax,[batch_err]
    mov dword [batch_err],0
    neg rax
.ret:
    add rsp,8
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; kfd_fini -> void
; ----------------------------------------------------------------------------
kfd_fini:
    lea rdx,[ioc_buf]
    mov eax,[queue_id]
    mov [rdx+0],eax
    mov edi,[fd_kfd]
    mov esi,AMDKFD_IOC_DESTROY_QUEUE
    mov eax,SYS_ioctl
    syscall

    mov edi,[fd_drm]
    mov eax,SYS_close
    syscall
    mov edi,[fd_kfd]
    mov eax,SYS_close
    syscall
    ret
