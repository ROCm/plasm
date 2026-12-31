# plasm-tools: the CPU build box for the gfx1103 (RDNA3 APU) port.
# ROCm LLVM >= 20 (gfx1201 lift + gfx11 assembly), nasm, GNU binutils, gcc, python3+numpy,
# and the ROCr runtime (hsa_ref.c of the P1 test links libhsa-runtime64; the engine needs none).
# The repo builds and tests inside this image; the static engine binaries it links also run
# on the host (they open /dev/kfd directly, no ROCm userland).
FROM ubuntu:noble

ARG ROCM_APT=7.2.4
ARG UBUNTU_CODENAME=noble

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl gnupg \
    && mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://repo.radeon.com/rocm/rocm.gpg.key \
       | gpg --dearmor -o /etc/apt/keyrings/rocm.gpg \
    && echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/rocm.gpg] https://repo.radeon.com/rocm/apt/${ROCM_APT} ${UBUNTU_CODENAME} main" \
       > /etc/apt/sources.list.d/rocm.list \
    && printf 'Package: *\nPin: release o=repo.radeon.com\nPin-Priority: 600\n' \
       > /etc/apt/preferences.d/rocm-pin-600 \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
      rocm-llvm rocm-core hsa-rocr-dev hsakmt-roct-dev \
      binutils gcc make python3 python3-numpy \
      libxml2 libvulkan1 mesa-vulkan-drivers \
    && rm -rf /var/lib/apt/lists/*

# Plasm's kernels use nasm >= 3.0 warning names (-w-reloc-rel, -w-reloc-abs). 3.00 is too strict: it rejects
# forward .bss references in the shared qwen4 engine ("absolute address can not be RIP-relative"), matching
# the CI action's note ("3.00 rejects the RIP-relative operands"); CI builds 3.02 from source.
ARG NASM_VER=3.02
RUN curl -fL "https://www.nasm.us/pub/nasm/releasebuilds/${NASM_VER}/nasm-${NASM_VER}.tar.gz" \
      | tar xz -C /tmp \
    && cd "/tmp/nasm-${NASM_VER}" \
    && ./configure --prefix=/usr/local >/dev/null \
    && make -j"$(nproc)" >/dev/null && make install >/dev/null \
    && rm -rf "/tmp/nasm-${NASM_VER}" && nasm -v | grep -q "${NASM_VER}"

ENV LLVM=/opt/rocm/llvm/bin
ENV PATH=/opt/rocm/llvm/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
ENV LD_LIBRARY_PATH=/opt/rocm/lib

WORKDIR /work
CMD ["/bin/bash"]
