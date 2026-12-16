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
