; The first word of padding after the HSA descriptor identifies the
; in-memory expert layout. It is not part of the on-disk checkpoint.
%define MM_EXPERT_TAG_OFFSET 64
%ifdef MM_TP_EXPERTS
%define MM_EXPERT_LAYOUT 'W4T1'
%else
%define MM_EXPERT_LAYOUT 'W4P1'
%endif
