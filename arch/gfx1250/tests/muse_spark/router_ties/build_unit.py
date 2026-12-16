"""Build the standalone router test. No device interaction."""
import argparse
import hashlib
from pathlib import Path
import subprocess

HERE = Path(__file__).resolve().parent
ENGINE = Path("arch/gfx1250/engines/muse_spark")
RUNTIME_SHA = "721f30e2e3f35ff24db054c155f909dbd2fec42e7e111eb7283920ff200c9ab8"


def checked(path, digest):
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        raise SystemExit(f"Unverified input {path}")
    return data


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("control", type=Path, help="source tree at e91e171")
    p.add_argument("fixed", type=Path, help="source tree with #32 and built engine")
    p.add_argument("output", type=Path, help="new build directory")
    args = p.parse_args()
    out = args.output.resolve()
    out.mkdir(parents=True)
    runtime = args.fixed / ENGINE / "build/kfd_mgpu.o"
    checked(runtime, RUNTIME_SHA)
    files = [s.split() for s in (HERE/"kernels.sha256").read_text().splitlines()]
    if len(files) != 16 or [x[1] for x in files[:8]] != [x[1] for x in files[8:]]:
        raise SystemExit("Expected two matching lists of eight images")
    with (out/"images.h").open("w") as h:
        for i, (digest, name) in enumerate(files):
            root = args.fixed if i >= 8 else args.control
            src = root / ENGINE / "kernels" / Path(name).with_suffix(".asm")
            obj = out / (str(i) + ".bin")
            subprocess.run(["nasm", "-DGFX1250_STRICT=1", "-I" + str(root/"toolchain/isa") + "/",
                            "-fbin", str(src), "-o", str(obj)], check=True)
            data = checked(obj, digest)
            if i >= 8:
                checked(args.fixed / ENGINE / "build" / name, digest)
            print(f"static const Byte image{i}[] = {{", file=h)
            for j in range(0, len(data), 32):
                print(",".join(map(str, data[j:j+32])) + ",", file=h)
            print("};", file=h)
        print("static const char *const names[8] = {", file=h)
        for _, name in files[:8]:
            print(f'    "{name}",', file=h)
        print("};", file=h)
        for typ, key, fmt in [("const Byte *const", "images", "image{}"),
                              ("const size_t", "lengths", "sizeof(image{})")]:
            print(f"static {typ} {key}[8][2] = {{", file=h)
            for i in range(8):
                print("    {" + fmt.format(i) + "," + fmt.format(i+8) + "},", file=h)
            print("};", file=h)
    binary = out/"router_unit"
    subprocess.run(["cc", "-std=c11", "-O2", "-Wall", "-Wextra", "-Werror", "-no-pie",
                    "-ffile-prefix-map=" + str(HERE) + "=.", "-I" + str(out), HERE/"stage.c", runtime, "-lm", "-lpthread",
                    "-o", binary], check=True)
    print(hashlib.sha256(binary.read_bytes()).hexdigest(), binary)


if __name__ == "__main__":
    main()
