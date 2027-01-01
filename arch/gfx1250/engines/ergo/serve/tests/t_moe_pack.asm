; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; t_moe_pack.asm: shared-object wrapper of serve/ergo_moe_pack.inc for t_moe_pack.py (ctypes; no libc).
; nasm -f elf64 -I<serve dir>/ t_moe_pack.asm -o t_moe_pack.o && ld -shared -o libt_moe_pack.so t_moe_pack.o
global ergo_pack_w:function, ergo_pack_s:function, ergo_pack_size:function
global ergo_pack_w_e:function, ergo_pack_s_e:function, ergo_pack_size_e:function
section .text
%include "ergo_moe_pack.inc"
section .note.GNU-stack noalloc noexec nowrite progbits
