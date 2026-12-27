; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; SysV x86-64. See docs/VERIFICATION.md for the supervisor's obligations.
%include "hotswap.inc"

%define HM_BEGIN      1
%define HM_ENQUEUE    2
%define HM_CLOSE      3
%define HM_FINISH     4
%define HM_STAGE      5
%define HM_RELEASE    6
%define HM_PROMOTE    7
%define HM_ROLLBACK   8
%define HM_EMERGENCY  9
%define HM_RECOVER   10
%define HM_COPY      11

; One manager per sealed context, held exclusively for the session.
struc HsManager
    .ctx:           resq 1
    .session:       resq 1
    .configuration: resq 1
    .policy:        resq 1
    .issued:        resq 1
    .owner:         resq 1
    .sequence:      resq 1
    .gate:          resd 1
    .open:          resb 1
    .closed:        resb 1
    .lost:          resb 1
    .submitted:     resb 1        ; count in flat images, Boolean otherwise
    .recovering:    resd 1
    .clear:         resd 1
    .minimum:       resd HS_CELL_CAP
endstruc

; Control for HM_COPY only. The supervisor supplies the contract and span
; metadata, and pins the 24-byte shared-VA argument block through finish.
struc HsCopy
    .contract: resq 1
    .dstSize:  resq 1
    .srcSize:  resq 1
    .readable: resq 1
    .writable: resq 1
    .ordered:  resq 1
endstruc

; Mutable per-call mailbox. The stage reply writes cell and serial.
; The begin reply writes batch and sequence. Retain session and owner too.
struc HsRequest
    .op:       resq 1
    .session:  resq 1
    .owner:    resq 1
    .batch:    resq 1
    .sequence: resq 1
    .slot:     resq 1
    .cell:     resq 1
    .serial:   resq 1
    .data:     resq 1             ; stage source or enqueue kernarg
    .count:    resq 1             ; stage bytes or enqueue dimension
    .lds:      resq 1             ; requested bytes
endstruc

; Exactly nine u64 fields per subject, in Plasm.Factory.Subject order.
; Image and incumbent IDs are bundle VAs within this session. The serial
; and publication sequence distinguish successive uses of those addresses.
struc HsEvidence
    .subject:       resq 9
    .authenticated: resq 1
    .expires:       resq 1
    .gate:          resq 1        ; 0 permit, 1 admission, 2 trial, 3 parity, 4 timing
    .passed:        resq 1        ; 1 required
endstruc

; Supervisor-owned input. Never accept this record from an image author.
struc HsControl
    .receipt:       resq 1        ; stage only
    .minimum:       resq 1        ; stage only, reviewed LDS minimum
    .restored:      resq 1        ; synthetic checkpoint claim in conformance tests only
    .now:           resq 1
    .author:        resq 1
    .reviewer:      resq 1
    .qualified:     resq 1
    .revoked:       resq 1
    .reports:       resq 1        ; exactly four
    .permit:        resb 5 * HsEvidence_size
endstruc
