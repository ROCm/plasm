cb_entry_status:
    mov     eax, [cb_failure]
    ret

; No more submissions after the host detects a failed wait or a device error.
; The server checks the negative result and holds without issuing another barrier.
cb_sync_checked:
    mov     eax, [cb_failure]
    test    eax, eax
    jnz     .ret
    sub     rsp, 8
    call    kfd_mgpu_sync_all
    add     rsp, 8
    test    eax, eax
    js      .host_failed
    lfence
    mov     rdx, [cb_timeout_page]
    xor     ecx, ecx
.scan:
    cmp     ecx, [g_n_gpus]
    jae     .ok
    cmp     dword [rdx], 0
    jne     .device_failed
    add     rdx, 64
    inc     ecx
    jmp     .scan
.ok:
    xor     eax, eax
.ret:
    ret
.host_failed:
    mov     dword [cb_failure], -1
    lea     rdi, [m_cb_wait_fail]
    sub     rsp, 8
    call    muse_print_str
    add     rsp, 8
    mov     rax, -1
    ret
.device_failed:
    mov     dword [cb_failure], -110
    sub     rsp, 8
    mov     [rsp], ecx
    mov     eax, [rdx]
    mov     [rsp + 4], eax
    lea     rdi, [m_cb_timeout]
    call    muse_print_str
    mov     edi, [rsp]
    call    muse_print_dec
    lea     rdi, [m_cb_bits]
    call    muse_print_str
    mov     edi, [rsp + 4]
    call    muse_print_dec
    lea     rdi, [m_cb_nl]
    call    muse_print_str
    add     rsp, 8
    mov     rax, -110
    ret
