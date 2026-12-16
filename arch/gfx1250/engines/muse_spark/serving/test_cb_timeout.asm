; Link the production checker with a private, short-budget copy of kernel 33.
bits 64
default rel
extern kfd_mgpu_sync_all
global cb_timeout_page, cb_sync_checked, cb_entry_status
global cb_test_image, cb_test_size
section .rodata
align 8
g_n_gpus: dd 4
m_cb_wait_fail: db 0
m_cb_timeout: db 0
m_cb_bits: db 0
m_cb_nl: db 0
align 8
cb_test_image: incbin "build/c2_ag_short.bin"
cb_test_size: dq $ - cb_test_image
section .bss
cb_timeout_page: resq 1
cb_failure: resd 1
section .text
muse_print_str:
muse_print_dec:
    ret                       ; the C test reports the expected failure
%include "cb_wait.inc"
section .note.GNU-stack noalloc noexec nowrite progbits
