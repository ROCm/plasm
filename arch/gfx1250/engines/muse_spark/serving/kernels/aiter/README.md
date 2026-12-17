# AITER gfx1250 Paged Attention SWA NASM Source

This directory contains annotated NASM encodings
(`k_pa_fp8_pertensorFp8_gqa8_blk256_hm_2tg_8w_qlen8_msk1_swa.asm`) derived from
the modified [ROCm/aiter](https://github.com/ROCm/aiter)
`hsa/gfx1250/pa_decode_bf16` code object under the MIT License (see `LICENSE`
in this directory). At build time, `serving/Makefile` assembles
`build/pa_fp8_pertensorFp8_gqa8_blk256_hm_2tg_8w_qlen8_msk1_swa.co` directly
via `$(NASM) -f bin`, reproducing the exact modified code object bytes
(`SHA-256 66194c96549b397f0b68dbe7f4e40aaded28c01b621222cf3d8b1c086d858f3c`).

## Provenance

- **Upstream repository:** `ROCm/aiter` (MIT License, Copyright © Advanced Micro Devices, Inc. All rights reserved.)
- **Upstream commit:** `3d4c106a1424d50104477415def6f7f6feaea4c3`
- **Upstream path:** `hsa/gfx1250/pa_decode_bf16/pa_fp8_pertensorFp8_gqa8_blk256_hm_2tg_8w_qlen8_msk1_swa.co`
- **Upstream SHA-256:** `15d5d4a7a9c6d315106abeee2d25a45fa1b1780a2519b521abe652e48f3987fe`
- **Modified no-preload SHA-256:** `66194c96549b397f0b68dbe7f4e40aaded28c01b621222cf3d8b1c086d858f3c`
- **NASM source:** `k_pa_fp8_pertensorFp8_gqa8_blk256_hm_2tg_8w_qlen8_msk1_swa.asm` (assembles bit-identically via `nasm -f bin` to the modified SHA-256 above)

## Local Modification (48-byte No-Preload Prologue)

Plasm's AQL dispatch path passes the kernarg pointer in `s[0:1]` with
`kernarg_preload = 0` (`user_sgpr = 2`). Relative to the upstream AITER object,
the annotated NASM source incorporates the 48-byte no-preload prologue at
exactly three locations while keeping every instruction after `.text+0x34`
(VA `0x1634`) bit-identical:

1. `KD+0x34` (file offset `0x5B4..0x5B7`): `rsrc2` `0x000013B4` -> `0x00001384` (`user_sgpr = 2`)
2. `KD+0x3A` (file offset `0x5BA..0x5BB`): `kernarg_preload` `0x0018` -> `0x0000`
3. `.text+0x04..+0x33` (file offset `0x604..0x633`): replaces the 12x `s_mov_b64` preload copies with explicit scalar loads from `s[0:1]`:
   ```asm
   s_and_b32   s1, s1, 0x1ffffff
   s_load_b256 s[32:39], s[0:1], 0x0
   s_load_b256 s[40:47], s[0:1], 0x20
   s_load_b128 s[16:19], s[0:1], 0x40
   s_load_b128 s[60:63], s[0:1], 0x50
   s_wait_kmcnt 0x0
   s_nop       0
   ```

`atom_v16_swa_co_parse()` in `../../atom_v16_bridge.c` verifies the ELF64
headers, AMDHSA kernel descriptor (`rsrc3=0x0870`, `rsrc1=0xC00C001F`,
`rsrc2=0x1384`, `kernel_props=0x0408`, `kernarg_preload=0`), and all 52 bytes of
`.text+0x00..+0x33` before mapping the code object into VRAM.
