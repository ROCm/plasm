; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Bootstrap the golden registry and expose only the scheduled manager.
; The kernel table is local to this object. No publication or recovery
; authority is present. Keep manager and schedule in protected storage.
bits 64
default rel
section .text
%ifdef HS_TEST_PERMITS
%error "a scheduled supervisor cannot accept test permits"
%endif
%define HS_FLAT
%define HS_GOLDEN_ONLY
%include "hotswap_core.asm"
%undef HS_FLAT
%define HS_PLAN_SUPERVISOR
global hs_init, hs_golden, hs_seal
%include "managed.asm"
