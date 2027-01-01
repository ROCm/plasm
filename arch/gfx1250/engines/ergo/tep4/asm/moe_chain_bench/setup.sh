#!/bin/bash
# One-time setup of the MoE chain bench (bench_moe_chain.py) in $MOE_BENCH_DATA (default /home/shaoclee/moe_bench_data).
# Needs a serve build (serve/: make -j16 all in the plasm container). Re-run after rebuilding serve: the shims are refreshed.
set -e
CB=$(cd "$(dirname "$0")" && pwd)
E=$(cd "$CB/../../.." && pwd)                       # engines/ergo
ISA=$(cd "$E/../../../../toolchain/isa" && pwd)
D=${MOE_BENCH_DATA:-/home/shaoclee/moe_bench_data}
mkdir -p $D/kern $D/img/serve $D/work $D/tools $D/logs
# host nasm = the container's binary (libc + libz only)
[ -x $D/tools/nasm ] || docker cp shaoclee-att-plsam:/usr/local/bin/nasm $D/tools/nasm
# spin stand-ins (router R, shared AR + norm AN)
for f in spin_v64 spin_v512 spinf_v512; do $D/tools/nasm -f bin -I$ISA/ $CB/kern/$f.asm -o $D/kern/$f.bin; done
# krun3 (tools/krun/krun.c + the bench patches), linked with the serve build's kfd runtime
gcc -O2 -no-pie $CB/krun3.c $E/serve/build/kfd_mgpu.o -lm -o $D/krun3
# weights (rng 123): Gluon shuffled W / WS + the column-split layout of tep4/build/wcache_plain
[ -s $D/wfiles/wd_cs.in ] && [ -s $D/wcache/wd_gs.bin ] || python3 $CB/gen_weights.py
# serve-image shims under the bench's names: the gather ups as _sx / _sxp, the 16-row up as _sxp, _sxpt as _sxp
shim() {  # shim DIR SERVE_NAME BENCH_NAME INC_DIR
  mkdir -p $D/img/serve/$1
  cp $E/serve/build/$2.bin $D/img/serve/$1/$3.bin
  sed "s/${2^^}_/${3^^}_/g" $4/$2.inc > $D/img/serve/$1/$3.inc
}
shim gx   ergo_asm_moe_up_sxg  ergo_asm_moe_up_sx  $E/tep4/asm
shim gxp  ergo_asm_moe_up_sxpg ergo_asm_moe_up_sxp $E/tep4/asm
shim sxf  ergo_asm_moe_up_sxf  ergo_asm_moe_up_sxp $E/tep4/asm
shim sxpt ergo_asm_moe_dn_sxpt ergo_asm_moe_dn_sxp $E/tep4/asm
shim iodc ergo_moe_dn_m16_n128_k512_iodc ergo_moe_dn_m16_n128_k512_iodc $E/tep4/kernels
# reference arms (YI / XI / GI / YF32 / YFD / F): research images + IOD-relaid Gluon down weights + shared-expert inputs, not
# rebuilt here: copied into $D/img/ref, $D/iod_dn, $D/work on 2027-01-01 (origins: /home/shaoclee/moe_archive/MANIFEST.md)
for f in img/ref/gx16 img/ref/gx32f img/ref/iod_dn/bin img/ref/iodf iod_dn/wd_gi_m16.bin iod_dn/wd_gi_m32.bin work/gate.in; do
  [ -e $D/$f ] || { echo "missing $D/$f (reference data, see MANIFEST.md)"; exit 1; }
done
echo "moe chain bench data ready in $D"
