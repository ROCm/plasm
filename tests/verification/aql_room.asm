; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; The gfx1250 runtime with four queues in host memory, for aql_room.c.
%include "kfd_mgpu.asm"

section .rodata
global room_state
room_state: dq g_gpus, g_n_gpus, g_mgpu_fatal, g_prof_on, g_stamp_armed, g_ring_stalls
global room_field
room_field: dd GpuCtx_size, GpuCtx.va_ring, GpuCtx.va_ptrs, GpuCtx.doorbell_ptr, GpuCtx.wptr_val
            dd GpuCtx.last_kick_wptr, GpuCtx.rd_cache, GpuCtx.ib_rec_mode
            dd AMD_Q_WRITE_DISP_ID, AMD_Q_READ_DISP_ID, MGPU_AQL_RING_PKTS, MGPU_RING_HEADROOM
section .note.GNU-stack noalloc noexec nowrite progbits
