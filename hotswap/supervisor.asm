; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Link this object instead of the raw registry and controller objects.
; Only bootstrap and the managed API are visible to other ELF objects.
; This is a link boundary. The supervisor must still protect its memory.
bits 64
default rel
section .text
%define HS_FLAT
%define HS_GOLDEN_ONLY
%include "hotswap_core.asm"
global hs_init, hs_golden, hs_seal
%include "managed.asm"
