; The TP4 CB loader sets the pointer at byte 248 on each rank.
; The header reserves bytes 64..255. Standalone tests leave the pointer zero.
%macro CB_TIMEOUT_HEADER 1
    times (240 - 64) db 0
%ifdef CB_TEST_SHORT_WAIT
    dd 0x54544243, %1             ; CBTT. The serving loader must reject this.
%else
    dd 0x31544243, %1             ; CBT1 and kernel ID
%endif
    dq 0
%endmacro

; Run only when the spin budget expires. Keep lane 0 and the rest of EXEC
; unchanged at the join. s80..s87 and SCC are dead at these sites.
; The word stays set until process restart. One bit per poll family.
%macro CB_TIMEOUT 1
    dd 0xBED04700                 ; s_get_pc_i64 s[80:81]
%%pc:
    R4_S_ADD_CO_U32     80, 80, 255
    dd (248 - (%%pc - $$))
    R4_S_ADD_CO_CI_U32  81, 81, 193     ; signed high word -1 plus carry
    R4_S_LOAD_B64       82, 80, 0
    R4_S_WAIT_KMCNT     0
    R4_S_OR_B32         84, 82, 83
    R4_S_CMP_EQ_U32     84, R_IMM(0)
    R4_S_CBRANCH_SCC1   %%done
    R4_S_WAIT_LOADCNT   0
    R4_S_WAIT_DSCNT     0
    R4_S_MOV_B32        85, S_EXEC_LO
    R4_S_MOV_B32        S_EXEC_LO, R_IMM(1)
    R4_V_READFIRSTLANE_B32 86, 0
    R4_V_READFIRSTLANE_B32 87, 1
    R4_V_MOV_B32_E32    0, R_IMM(0)
    R4_V_MOV_B32_LIT    1, (1 << %1)
    dd 0xEE0F4052, 0x008C0000, 0  ; global_atomic_or_b32 v0,v1,s[82:83] scope:SCOPE_SYS
    R4_S_WAIT_STORECNT  0
    R4_V_MOV_B32_E32    0, 86
    R4_V_MOV_B32_E32    1, 87
    R4_S_MOV_B32        S_EXEC_LO, 85
%%done:
%endmacro
