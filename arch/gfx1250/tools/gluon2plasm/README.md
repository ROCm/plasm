# gluon2plasm: compiled Gluon/Triton kernels -> plasm macro assembly (gfx1250)

Turns a kernel compiled by Triton for gfx1250 into plasm source that assembles byte-identical
to the compiler's code object, so compiler output can be the starting point for hand tuning.

1. `compile_util.py`: `compile_kernel(fn, args, num_warps=..., out_dir=..., tag=...)` compiles a
   Gluon or Triton kernel for `GPUTarget("hip", "gfx1250", 32)` with no GPU present and writes
   `<tag>.hsaco`, `.s`, `.ttgir`, `.llir` and `<tag>.json` (registers, LDS, kernarg layout).
   Integer arguments are specialized as the JIT would (== 1 becomes constexpr, multiples of 16
   get `tt.divisibility`), unless the kernel lists them in `do_not_specialize`.
2. `hsaco2plasm.py <tag> --build <dir> --out <dir>`: one kernel -> `<name>.bin` (64 B descriptor,
   code at 256), `<name>.asm` (descriptor and code as `dd` words with the llvm-objdump text) and
   `<name>.inc` (launch geometry and kernarg offsets). Refuses relocations, private segments,
   dynamic stacks, VGPR spills, wave64 and legacy `s_waitcnt`.
3. `plasm_asm.py --inc toolchain/isa/gfx1250_ext.inc <name>.dd.asm...`: decodes every word with
   `g1250_isa.py` (which raises on any bit it cannot account for), writes `<name>.asm` as one
   `G1250_*` macro call an instruction with branch targets as labels, and regenerates the include
   with exactly the macros those kernels use (reusing macros from plasm's base gfx1250 include,
   `gfx1250_strict.inc`, where the encoding is identical). Check byte parity with `nasm -f bin` +
   `cmp` afterwards.

`gfx1250_ext.inc` is generated over every kernel that includes it: when adding kernels, run
`plasm_asm.py` over all of them together (today: `arch/gfx1250/engines/ergo/tep4`, whose
`gluon/regen.sh` is a complete example of steps 1-3 with parity and verifier checks).

Field layouts in `g1250_isa.py` were read off `llvm-mc -mcpu=gfx1250 -show-encoding` (`probe/`).
Covered: SOP1/SOP2/SOPC/SOPK/SOPP, SMEM, VGLOBAL, VBUFFER, VDS, VOP1/VOP2/VOPC, VOP3/VOP3SD,
VOP3P, the VOP3PX2 WMMA-scale prefix, VOPD, VOPD3, DPP16 (VOP1/VOP2/VOP3) and TDM. Not covered:
DPP8, VOPC-DPP, and instruction forms that did not occur in the converted kernels (the decoder
stops with an error naming them). Registers above v255 appear as their low 8 bits, with
`s_set_vgpr_msb` selecting the bank, as llvm-objdump prints them.
