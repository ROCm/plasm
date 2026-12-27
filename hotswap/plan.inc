; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

%include "managed.inc"

; General supervisor only. The manager, schedule and requests are private,
; disjoint and serialized. Keep the rows and arguments immutable through
; drain. The two flat fixtures use HsManager and their built-in schedules.
struc HsPlanManager
    .base:          resb HsManager_size
    .next:          resq 1
    .limit:         resq 1
endstruc

; HM_BEGIN control in the planned API. Rows form an array of HsSubmission.
struc HsSchedule
    .rows:          resq 1
    .count:         resq 1
endstruc

struc HsSubmission
    .op:            resq 1        ; HM_ENQUEUE or HM_COPY
    .slot:          resq 1
    .data:          resq 1        ; argument address
    .count:         resq 1
    .lds:           resq 1
endstruc
