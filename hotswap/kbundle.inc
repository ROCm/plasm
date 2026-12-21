; ============================================================================
; hotswap/kbundle.inc - Plasm kernel bundle ABI (version 1), all GPU targets
;
; A kernel bundle is ONE immutable, self-describing code object:
;
;   +0x000 .. +0x03F   the target's 64-byte HSA kernel descriptor, unchanged
;                      (LDS, scratch, kernarg size, entry offset, RSRC3, RSRC1,
;                      RSRC2, kernel_code_properties)
;   +0x040 .. +0x0FF   192-byte bundle header (this file), sealed by a CRC-32C
;   +0x100 ..          machine code (entry offset is always 256)
;
; Bytes 64..255 are zero padding in the legacy kernel blobs, which every
; runtime ignores, so a bundle is also a valid legacy blob: the address of a
; bundle IS a kernel descriptor address for kfd_enqueue on all eight targets.
;
; Everything a launch needs travels with the code and is published by one
; pointer: RSRC1, RSRC2 (static LDS folded in), RSRC3, the wave size, the LDS,
; scratch and kernarg sizes, the launch shape and the generation. Nothing is
; kept in separately updated fields, so a swap can never pair new code with old
; resources.
;
; The same layout is defined for the tools in toolchain/verify/kbundle.py
; (which builds, checks and seals bundles); the two are compared by
; toolchain/verify/tests/test_kbundle.py.
; ============================================================================

%ifndef PLASM_KBUNDLE_INC
%define PLASM_KBUNDLE_INC

; --- layout ------------------------------------------------------------------
%define KB_DESC_BYTES       64
%define KB_HDR_OFF          64
%define KB_HDR_BYTES        192
%define KB_CODE_OFF         256
%define KB_MAGIC            0x424B4C50      ; 'PLKB'
%define KB_ABI_VERSION      1
%define KB_PAGE             4096            ; a bundle starts on its own page
%define KB_GUARD_BYTES      4096            ; executable guard after the code, filled with s_endpgm

; --- HSA kernel descriptor fields (identical offsets on all eight targets) -----
%define KD_LDS_BYTES        0x00            ; u32 group_segment_fixed_size
%define KD_SCRATCH_BYTES    0x04            ; u32 private_segment_fixed_size
%define KD_KERNARG_BYTES    0x08            ; u32 kernarg_size
%define KD_ENTRY_OFF        0x10            ; s64 kernel_code_entry_byte_offset
%define KD_RSRC3            0x2C            ; u32 compute_pgm_rsrc3
%define KD_RSRC1            0x30            ; u32 compute_pgm_rsrc1
%define KD_RSRC2            0x34            ; u32 compute_pgm_rsrc2
%define KD_KCP              0x38            ; u16 kernel_code_properties

%define KD_KCP_KERNARG_PTR  0x0008          ; kernarg segment pointer in s[0:1]
%define KD_KCP_WAVE32       0x0400          ; wave32 (clear = wave64)

; --- bundle header fields (offsets from the start of the bundle) ---------------
%define KB_MAGIC_OFF        0x40            ; u32 KB_MAGIC
%define KB_ABI              0x44            ; u16 KB_ABI_VERSION
%define KB_HDR_SIZE         0x46            ; u16 KB_HDR_BYTES
%define KB_TARGET           0x48            ; u16 KB_TGT_*
%define KB_WAVE             0x4A            ; u8  32 | 64
%define KB_QUEUE            0x4B            ; u8  KB_Q_*
%define KB_FLAGS            0x4C            ; u32 KB_F_*
%define KB_GENERATION       0x50            ; u64 generation of this image (0 = golden)
%define KB_SLOT             0x58            ; u32 kernel slot the image was built for (KB_SLOT_ANY = any)
%define KB_CONTRACT         0x5C            ; u32 kernarg / effect contract id
%define KB_BUNDLE_BYTES     0x60            ; u32 descriptor + header + code
%define KB_CODE_BYTES       0x64            ; u32 machine code bytes (multiple of 4)
%define KB_RSRC1            0x68            ; u32 == descriptor RSRC1
%define KB_RSRC2            0x6C            ; u32 descriptor RSRC2 with the static LDS size folded in
%define KB_RSRC3            0x70            ; u32 == descriptor RSRC3
%define KB_KCP              0x74            ; u16 == descriptor kernel_code_properties
%define KB_RSRC3_KIND       0x76            ; u8  KB_R3_*
%define KB_BARRIER          0x77            ; u8  default barrier class of a launch (0 none, 1 agent, 2 system)
%define KB_VGPRS            0x78            ; u16 VGPRs used
%define KB_SGPRS            0x7A            ; u16 SGPRs used
%define KB_AGPRS            0x7C            ; u16 accumulation registers used (CDNA), else 0
%define KB_USER_SGPRS       0x7E            ; u16 user SGPRs preloaded by the dispatcher
%define KB_LDS_BYTES        0x80            ; u32 static LDS bytes per workgroup == descriptor
%define KB_LDS_DYN_MAX      0x84            ; u32 largest dynamic LDS a launch may ask for (0 = static only)
%define KB_SCRATCH_BYTES    0x88            ; u32 scratch bytes per wave == descriptor
%define KB_KERNARG_BYTES    0x8C            ; u32 == descriptor
%define KB_WG_SIZE          0x90            ; u32 threads per workgroup, a multiple of the wave size
%define KB_GRID_MUL         0x94            ; u32 threads = ceil(n * grid_mul / 2^grid_shr), n = contract dimension
%define KB_GRID_SHR         0x98            ; u32
%define KB_GUARD            0x9C            ; u32 executable guard bytes the loader places after the code
%define KB_ISA_HASH         0xA0            ; u64 identity of the assembler that produced the code
%define KB_VERIFIER_HASH    0xA8            ; u64 identity of the static rule set that passed the image
%define KB_SOURCE_HASH      0xB0            ; u64 identity of the kernel source
%define KB_NAME             0xB8            ; char[64] zero-terminated name (diagnostics only)
%define KB_NAME_BYTES       64
%define KB_RSVD             0xF8            ; u32 zero
%define KB_CRC              0xFC            ; u32 CRC-32C of bundle[0 .. bundle_bytes) with this field as zero

%if (KB_CRC + 4) != (KB_HDR_OFF + KB_HDR_BYTES)
%error "kbundle.inc: header layout does not fill bytes 64..255"
%endif
%if (KB_NAME + KB_NAME_BYTES) != KB_RSVD
%error "kbundle.inc: header name field is misplaced"
%endif

%define KB_SLOT_ANY         0xFFFFFFFF

; Identity of the static rule set of toolchain/verify/kbundle.py (KB_RULESET there): the
; value a host passes to hs_init to accept only images that passed that rule set.
%define KB_VERIFIER_HASH_V1 0x07DE5B0C425BE88D

; --- header flags ----------------------------------------------------------------
%define KB_F_GOLDEN         0x00000001      ; reviewed baseline image of its slot
%define KB_F_CANDIDATE      0x00000002      ; evolved image; never a golden
%define KB_F_VERIFIED       0x00000004      ; static gate (Gate 1) receipt: verifier_hash names the rule set
%define KB_F_NONCANONICAL   0x00000008      ; image relies on a reviewed non-canonical encoding (goldens only)
%define KB_F_KNOWN          0x0000000F      ; every other bit must be zero

; --- queue kinds: who turns the descriptor into a launch ---------------------------
%define KB_Q_PM4            1               ; host writes COMPUTE_PGM_LO/HI + RSRC1/2/3 (direct PM4 queue)
%define KB_Q_AQL            2               ; command processor reads the descriptor (AQL kernel_object)

; --- meaning of COMPUTE_PGM_RSRC3 ---------------------------------------------------
%define KB_R3_ZERO          0               ; must be zero (gfx1030)
%define KB_R3_INST_PREF     1               ; instruction prefetch size (gfx11, gfx12)
%define KB_R3_ACCUM         2               ; accumulation-register offset (CDNA)

; --- how host writes to GPU-visible memory become visible ---------------------------
%define KB_FLUSH_NONE       0               ; unified memory: nothing to flush
%define KB_FLUSH_HDP        1               ; VRAM behind a PCI BAR: flush the host data path

; --- targets (stable ids; index into kb_targets) -------------------------------------
%define KB_TGT_GFX1201      1               ; RDNA4  Radeon AI PRO R9700 / RX 9070 XT
%define KB_TGT_GFX1250      2               ; MI400-class
%define KB_TGT_GFX1151      3               ; RDNA3.5 APU
%define KB_TGT_GFX1100      4               ; RDNA3 (gfx1100, gfx1101, gfx1102)
%define KB_TGT_GFX1030      5               ; RDNA2
%define KB_TGT_GFX950       6               ; CDNA4
%define KB_TGT_GFX942       7               ; CDNA3
%define KB_TGT_GFX90A       8               ; CDNA2
%define KB_TGT_COUNT        8

; --- per-target facts the loader validates a bundle against (one 64-byte row) --------
%define KBT_ID              0x00            ; u16 KB_TGT_*
%define KBT_WAVE            0x02            ; u8  qualified wave size
%define KBT_QUEUE           0x03            ; u8  KB_Q_* used by the engines
%define KBT_GFX_VERSION     0x04            ; u32 KFD topology gfx_target_version
%define KBT_VGPR_MAX        0x08            ; u16 vector registers (VGPR + AGPR on CDNA)
%define KBT_SGPR_MAX        0x0A            ; u16
%define KBT_VGPR_GRANULE    0x0C            ; u8  registers per RSRC1.VGPRS unit
%define KBT_SGPR_GRANULE    0x0D            ; u8  registers per RSRC1.SGPRS unit, 0 = not encoded
%define KBT_RSRC3_KIND      0x0E            ; u8  KB_R3_*
%define KBT_FLUSH           0x0F            ; u8  KB_FLUSH_*
%define KBT_RSRC1_COUNTS    0x10            ; u32 RSRC1 bits that hold register counts; all others are pinned to the golden
%define KBT_RSRC3_MASK      0x14            ; u32 RSRC3 bits a bundle may set
%define KBT_RSRC3_LEGACY    0x18            ; u32 RSRC3 value a legacy runtime programs once at init
%define KBT_KCP             0x1C            ; u16 required kernel_code_properties
%define KBT_LDS_UNIT_LOG2   0x1E            ; u8  log2(bytes per RSRC2.LDS_SIZE unit)
%define KBT_LDS_FIELD_SHIFT 0x1F            ; u8  bit position of RSRC2.LDS_SIZE
%define KBT_LDS_FIELD_MASK  0x20            ; u32 RSRC2.LDS_SIZE mask (unshifted)
%define KBT_LDS_MAX         0x24            ; u32 LDS bytes per workgroup
%define KBT_WG_MAX          0x28            ; u32 threads per workgroup
%define KBT_ENDPGM          0x2C            ; u32 s_endpgm encoding (guard fill)
%define KBT_NAME            0x30            ; char[16]
%define KBT_BYTES           64

; KB_TARGET_ROW id, name, wave, queue, gfx_version, vgpr_max, sgpr_max, vgpr_granule, sgpr_granule,
;               rsrc3_kind, flush, rsrc3_mask, rsrc3_legacy, kcp, lds_max, endpgm
%macro KB_TARGET_ROW 16
%%row:
    dw (%1)
    db (%3), (%4)
    dd (%5)
    dw (%6), (%7)
    db (%8), (%9), (%10), (%11)
    dd 0x000003FF                           ; RSRC1.VGPRS [5:0] + RSRC1.SGPRS [9:6]
    dd (%12), (%13)
    dw (%14)
    db 9, 15                                ; RSRC2.LDS_SIZE: 512-byte units at bit 15
    dd 0x000001FF
    dd (%15)
    dd 1024
    dd (%16)
%%name:
    db %2
    times (16 - ($ - %%name)) db 0
%if ($ - %%row) != KBT_BYTES
%error "kbundle.inc: target row is not KBT_BYTES long"
%endif
%endmacro

; KB_TARGET_TABLE - emit kb_targets: one row per target, indexed by (KB_TGT_* - 1).
; The values are checked against llvm-mc's .amdhsa_kernel output for every target by
; toolchain/verify/tests/test_kbundle.py.
%macro KB_TARGET_TABLE 0
align 16, db 0
kb_targets:
    KB_TARGET_ROW KB_TGT_GFX1201, "gfx1201", 32, KB_Q_PM4, 120001, 256, 106,  8, 0, KB_R3_INST_PREF, KB_FLUSH_HDP,  0x00000FF0, 0x10, 0x0408,  65536, 0xBFB00000
    KB_TARGET_ROW KB_TGT_GFX1250, "gfx1250", 32, KB_Q_AQL, 120500, 256, 106, 16, 0, KB_R3_INST_PREF, KB_FLUSH_HDP,  0x00000FF0, 0x10, 0x0408, 327680, 0xBFB00000
    KB_TARGET_ROW KB_TGT_GFX1151, "gfx1151", 32, KB_Q_PM4, 110501, 256, 106,  8, 0, KB_R3_INST_PREF, KB_FLUSH_NONE, 0x000003F0, 0x10, 0x0408,  65536, 0xBFB00000
    KB_TARGET_ROW KB_TGT_GFX1100, "gfx1100", 32, KB_Q_PM4, 110000, 256, 106,  8, 0, KB_R3_INST_PREF, KB_FLUSH_HDP,  0x000003F0, 0x10, 0x0408,  65536, 0xBFB00000
    KB_TARGET_ROW KB_TGT_GFX1030, "gfx1030", 32, KB_Q_PM4, 100300, 256, 106,  8, 0, KB_R3_ZERO,      KB_FLUSH_HDP,  0x00000000, 0x00, 0x0408,  65536, 0xBF810000
    KB_TARGET_ROW KB_TGT_GFX950,  "gfx950",  64, KB_Q_AQL,  90500, 512, 102,  8, 8, KB_R3_ACCUM,     KB_FLUSH_HDP,  0x0000003F, 0x00, 0x0008,  65536, 0xBF810000
    KB_TARGET_ROW KB_TGT_GFX942,  "gfx942",  64, KB_Q_AQL,  90402, 512, 102,  8, 8, KB_R3_ACCUM,     KB_FLUSH_HDP,  0x0000003F, 0x00, 0x0008,  65536, 0xBF810000
    KB_TARGET_ROW KB_TGT_GFX90A,  "gfx90a",  64, KB_Q_AQL,  90010, 512, 102,  8, 8, KB_R3_ACCUM,     KB_FLUSH_HDP,  0x0000003F, 0x00, 0x0008,  65536, 0xBF810000
kb_targets_end:
%endmacro

%endif ; PLASM_KBUNDLE_INC
