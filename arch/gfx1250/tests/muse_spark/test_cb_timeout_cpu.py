"""Check the serving images and error latch without loading a device runtime."""
import re
import shutil
import struct
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[4]
SERVING = ROOT / "arch/gfx1250/engines/muse_spark/serving"


def test_collective_timeout(tmp_path):
    for tool in ("make", "nasm", "gcc"):
        if not shutil.which(tool):
            pytest.skip(f"requires {tool}")
    source = (SERVING / "muse_batch_816b.asm").read_text()
    table = source.split("cb_kname_tbl:\n", 1)[1].split("\n\n", 1)[0]
    names = dict(re.findall(r"^(kn_\w+):\s+db '([^']+)'", source, re.M))
    slots = re.findall(r"\bkn_\w+", table)
    bitmap = source.split("cb_has_timeout:\n", 1)[1].splitlines()[0].split("db ")[1]
    flags = list(map(int, bitmap.split(",")))
    assert len(slots) == len(flags)
    kernels = {i: names[slots[i]] for i, bit in enumerate(flags) if bit}
    build = tmp_path / "build"
    short = build / "c2_ag_short.bin"
    subprocess.run(["make", "-s", "-j4", "ARCH=gfx1250-strict", "SPX_TP4=1",
                    f"BUILD={build}", short, *(build / name for name in kernels.values())],
                   cwd=SERVING, check=True)
    for index, name in kernels.items():
        image = (build / name).read_bytes()
        assert struct.unpack_from("<4sIQ", image, 240) == (b"CBT1", index, 0)
    ref = (build / kernels[33]).read_bytes()
    probe = short.read_bytes()
    assert len(ref) == len(probe)
    assert struct.unpack_from("<4sIQ", probe, 240) == (b"CBTT", 33, 0)
    changed = [i for i, pair in enumerate(zip(ref, probe)) if pair[0] != pair[1]]
    _, off, last = changed
    assert changed[0] == 243 and last == off + 3
    assert struct.unpack_from("<I", ref, off)[0] == 0x4000000
    assert struct.unpack_from("<I", probe, off)[0] == 4

    # Link the real wait helper to a host stub. No queue implementation.
    obj = tmp_path / "wait.o"
    subprocess.run(["nasm", "-felf64", f"-I{SERVING}/", SERVING / "test_cb_timeout.asm",
                    "-o", obj], cwd=tmp_path, check=True)
    exe = tmp_path / "wait"
    subprocess.run(["gcc", "-Wall", "-Wextra", "-Werror", "-O2", "-no-pie",
                    obj, "-x", "c", "-", "-o", exe], input=STUB, text=True, check=True)
    for mode in ("host", "first", "last"):
        subprocess.run([exe, mode], check=True, timeout=3)


def test_mirror_cb_fault_latches_sv_gpu_fault(tmp_path):
    """Verify sv_cb_mirror_c1_prefix sets sv_gpu_fault on negative CB returns, not on no-work."""
    for tool in ("nasm", "gcc"):
        if not shutil.which(tool):
            pytest.skip(f"requires {tool}")
    source = (SERVING / "muse_serve_816b.asm").read_text()
    mirror_body = source[source.index(".mir_lp:"):source.index(".mir_ret:")]
    lines = mirror_body.splitlines()

    def branch_after(marker, prefix):
        idx = next(i for i, l in enumerate(lines) if marker in l)
        for l in lines[idx + 1:idx + 5]:
            if l.strip().startswith(prefix):
                return l
        raise AssertionError(f"missing {prefix} after {marker}")

    nowork_br = branch_after("SchedBatch.M_total", "jle")
    fwd_br = branch_after("call    muse_cb_forward_816b", "js")
    df_br = branch_after("call    muse_cb_dflash2_step", "js")
    tail_start = mirror_body.index("jmp     .mir_reap")
    tail = mirror_body[tail_start:]

    driver = f"""
bits 64
default rel
extern sched_cancel_req, sched_reap_finished
global run_mirror_case, sv_gpu_fault, sv_cb_sched
section .bss
sv_gpu_fault: resd 1
sv_cb_sched:  resb 64
section .text
run_mirror_case:
    push r14
    xor r14d, r14d
    cmp edi, 0
    jne .chk_fwd
    xor eax, eax
    test eax, eax
{nowork_br}
    ud2
.chk_fwd:
    cmp edi, 1
    jne .chk_df
    mov eax, -110
    test eax, eax
{fwd_br}
    ud2
.chk_df:
    mov eax, -1
    test eax, eax
{df_br}
    ud2
{tail}
.mir_ret:
    pop r14
    ret
section .note.GNU-stack noalloc noexec nowrite progbits
"""
    drv_asm = tmp_path / "mir_drv.asm"
    drv_obj = tmp_path / "mir_drv.o"
    drv_exe = tmp_path / "mir_drv"
    drv_asm.write_text(driver)
    subprocess.run(["nasm", "-felf64", str(drv_asm), "-o", str(drv_obj)], check=True)
    subprocess.run(
        ["gcc", "-Wall", "-Wextra", "-Werror", "-O2", "-no-pie", str(drv_obj), "-x", "c", "-", "-o", str(drv_exe)],
        input="""
#include <assert.h>
#include <stdint.h>
extern void run_mirror_case(int mode);
extern int sv_gpu_fault;
static int cancels, reaps;
void sched_cancel_req(void *s, int slot) { (void)s; (void)slot; cancels++; }
void sched_reap_finished(void *s, int slot) { (void)s; (void)slot; reaps++; }
int main(void) {
    sv_gpu_fault = 0; cancels = reaps = 0;
    run_mirror_case(0); /* ordinary no-work */
    assert(sv_gpu_fault == 0 && cancels == 1 && reaps == 1);

    sv_gpu_fault = 0; cancels = reaps = 0;
    run_mirror_case(1); /* muse_cb_forward_816b negative return */
    assert(sv_gpu_fault == 1 && cancels == 1 && reaps == 1);

    sv_gpu_fault = 0; cancels = reaps = 0;
    run_mirror_case(2); /* muse_cb_dflash2_step negative return */
    assert(sv_gpu_fault == 1 && cancels == 1 && reaps == 1);
    return 0;
}
""",
        text=True, check=True,
    )
    subprocess.run([str(drv_exe)], check=True, timeout=3)


STUB = """
#include <assert.h>
#include <stdint.h>
#include <string.h>

extern volatile uint32_t *cb_timeout_page;
extern int cb_entry_status(void), cb_sync_checked(void);
static int calls, result;

int64_t kfd_mgpu_sync_all(void) {
    ++calls;
    return result;
}

int main(int argc, char **argv) {
    uint32_t page[1024] = {0};
    cb_timeout_page = page;
    assert(argc == 2 && cb_entry_status() == 0 && cb_sync_checked() == 0);
    const int host = strcmp(argv[1], "host") == 0;
    if (host) {
        cb_timeout_page = 0;  // Unreadable after host wait failure.
        result = -1;
    } else {
        page[!strcmp(argv[1], "first") ? 0 : 48] = 0x8001;
    }
    const int error = host ? -1 : -110;
    assert(cb_sync_checked() == error);
    cb_timeout_page = 0;
    result = 0;
    assert(cb_entry_status() == error && cb_sync_checked() == error);
    assert(calls == 2);
    return 0;
}
"""
