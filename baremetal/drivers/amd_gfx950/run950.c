// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
//
// run950: starts an MI355X (gfx950, SPX) from user space with no GPU driver loaded, runs a command
// on it and leaves the GPU as amdgpu's unload had left it.
//
//   run950 save DEV STATE                            amdgpu loaded: record what its unload changes
//   run950 run DEV STATE FWDIR SECONDS CMD [ARG...]  amdgpu unloaded; CMD is built with BAREMETAL=1
//
// DEV is the GPU's directory under /sys/bus/pci/devices. FWDIR holds gc_9_5_0_mec.bin and
// gc_9_5_0_rlc.bin. SECONDS limits the run of CMD. Needs root.
//
// The steps follow amdgpu; the comments name its functions:
//   1. PSP: ring, TMR, the MEC and RLC firmware.
//   2. GFXHUB of every XCC, and a page table for VMID 0 that maps 64 GiB of VRAM as MTYPE RW in 1 GiB
//      pages. Rings, signals and host-visible buffers stay in the system aperture (MTYPE UC).
//   3. RLC and MEC of every XCC, then one AQL queue over all 8 XCCs with the MQDs KFD writes.
//   4. CMD. It gets the BAR files as descriptors BM_FD and finds the queue and the memory through
//      a parameter page (arch/gfx950/runtime/baremetal.inc).
//   5. The way back in the order of amdgpu's unload. Every changed register gets its old value.
//
// NPS2 (two halves of the memory): amdgpu then has no mode with one compute partition, run950 makes one
// for the run. XCC 0..3 are near the first half, XCC 4..7 near the second. The data heap alternates
// between the halves every 16 GiB and is MTYPE NC: RW is coherent only among the XCCs of one half.
//
// Exit: 0 CMD returned 0, 1 setup error, 2 usage, 3 the GPU is not in the expected state (nothing
// was sent to it), 4 the start failed, 5 CMD failed or ran out of time, 6 the GPU did not return
// to its state at the start: reboot before loading a driver.
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define NXCC 8
#define GIB (1ull << 30)

// ---- registers (dword offsets) and fields: amdgpu's asic_reg headers ----

// NBIO segment 2, nbio_7_9_0_offset.h
#define RCC_DOORBELL_APER_EN 0x00c0
#define RCC_CONFIG_MEMSIZE 0x00c3
#define REMAP_HDP_MEM_FLUSH_CNTL 0x012d
#define PARTITION_MEM_STATUS 0x0164  // NPS_MODE: bit n - 1 for NPSn, from bit 4
#define MMIO_REG_HOLE_OFFSET 0x1a000u  // nbio_v7_9_set_reg_remap

// MP0 segment 0, mp_13_0_6_offset.h
#define C2PMSG_64 0x0080
#define C2PMSG_67 0x0083
#define C2PMSG_69 0x0085
#define C2PMSG_70 0x0086
#define C2PMSG_71 0x0087
#define C2PMSG_81 0x0091

// MP1 segment 0: smu_v13_0_6_set_smu_mailbox_registers, smu_v13_0_6_ppsmc.h
#define SMU_MESSAGE 0x0282
#define SMU_ARGUMENT 0x0292
#define SMU_RESPONSE 0x029a
#define PPSMC_MSG_PREPARE_FOR_DRIVER_UNLOAD 0x34

// GC segment 0, gc_9_4_3_offset.h
#define GRBM_STATUS2 0x0002
#define GRBM_SOFT_RESET 0x0008
#define GRBM_GFX_CNTL 0x0022
#define CP_MEC_CNTL 0x008d
#define SH_MEM_CONFIG 0x030d
#define SQ_CMD 0x037b
#define VM_L2_CNTL 0x0820
#define VM_L2_CNTL2 0x0821
#define VM_L2_CNTL3 0x0822
#define VM_L2_PROTECTION_FAULT_STATUS 0x082b
#define VM_CONTEXT0_CNTL 0x0860
#define VM_INVALIDATE_ENG0_REQ 0x0883
#define VM_INVALIDATE_ENG0_ACK 0x0895
#define VM_INVALIDATE_ENG0_ADDR_RANGE_LO32 0x08a7
#define VM_INVALIDATE_ENG0_ADDR_RANGE_HI32 0x08a8
#define VM_CONTEXT0_PAGE_TABLE_BASE_ADDR_LO32 0x08cb
#define VM_CONTEXT0_PAGE_TABLE_BASE_ADDR_HI32 0x08cc
#define VM_CONTEXT0_PAGE_TABLE_START_ADDR_LO32 0x08eb
#define VM_CONTEXT0_PAGE_TABLE_START_ADDR_HI32 0x08ec
#define VM_CONTEXT0_PAGE_TABLE_END_ADDR_LO32 0x090b
#define VM_CONTEXT0_PAGE_TABLE_END_ADDR_HI32 0x090c
#define MC_VM_FB_OFFSET 0x0947
#define MC_VM_XGMI_LFB_CNTL 0x0957
#define MC_VM_XGMI_LFB_SIZE 0x0958
#define MC_VM_FB_LOCATION_BASE 0x095c
#define MC_VM_AGP_TOP 0x095e
#define MC_VM_AGP_BOT 0x095f
#define MC_VM_SYSTEM_APERTURE_LOW_ADDR 0x0961
#define MC_VM_SYSTEM_APERTURE_HIGH_ADDR 0x0962
#define MC_VM_MX_L1_TLB_CNTL 0x0963
#define CP_MEC_DOORBELL_RANGE_LOWER 0x105c
#define CP_MEC_DOORBELL_RANGE_UPPER 0x105d
#define CP_INT_CNTL_RING0 0x106a
#define CP_PQ_WPTR_POLL_CNTL 0x1083
#define CP_PQ_WPTR_POLL_CNTL1 0x1084
#define CP_PQ_STATUS 0x10b8
#define CP_MQD_BASE_ADDR 0x1245
#define CP_MQD_BASE_ADDR_HI 0x1246
#define CP_HQD_ACTIVE 0x1247
#define CP_HQD_VMID 0x1248
#define CP_HQD_PERSISTENT_STATE 0x1249
#define CP_HQD_PIPE_PRIORITY 0x124a
#define CP_HQD_QUEUE_PRIORITY 0x124b
#define CP_HQD_QUANTUM 0x124c
#define CP_HQD_PQ_BASE 0x124d
#define CP_HQD_PQ_BASE_HI 0x124e
#define CP_HQD_PQ_RPTR 0x124f
#define CP_HQD_PQ_RPTR_REPORT_ADDR 0x1250
#define CP_HQD_PQ_RPTR_REPORT_ADDR_HI 0x1251
#define CP_HQD_PQ_WPTR_POLL_ADDR 0x1252
#define CP_HQD_PQ_WPTR_POLL_ADDR_HI 0x1253
#define CP_HQD_PQ_DOORBELL_CONTROL 0x1254
#define CP_HQD_PQ_CONTROL 0x1256
#define CP_HQD_IB_CONTROL 0x125a
#define CP_HQD_IQ_TIMER 0x125b
#define CP_HQD_DEQUEUE_REQUEST 0x125d
#define CP_HQD_HQ_STATUS0 0x1265
#define CP_MQD_CONTROL 0x1267
#define CP_HQD_EOP_BASE_ADDR 0x126a
#define CP_HQD_EOP_BASE_ADDR_HI 0x126b
#define CP_HQD_EOP_CONTROL 0x126c
#define CP_HQD_EOP_RPTR 0x126d
#define CP_HQD_ERROR 0x1278
#define CP_HQD_AQL_CONTROL 0x127a
#define CP_HQD_PQ_WPTR_LO 0x127b
#define CP_HQD_PQ_WPTR_HI 0x127c
#define CP_HQD_AQL_DISPATCH_ID_HI 0x127f

// GC segment 1
#define GRBM_GFX_INDEX 0x2200
#define RLC_CNTL 0x4c00
#define RLC_STAT 0x4c04
#define RLC_SAFE_MODE 0x4c05
#define RLC_GPM_STAT 0x4c40
#define RLC_CGCG_CGLS_CTRL 0x4c49
#define RLC_SERDES_CU_MASTER_BUSY 0x4c61
#define RLC_SERDES_NONCU_MASTER_BUSY 0x4c62
#define CP_HYP_XCP_CTL 0x5828

// fields, gc_9_4_3_sh_mask.h
#define SOFT_RESET_CP_CPF_CPC 0x60001u
#define MEC_HALT_BOTH 0x50000000u
#define MEC_DISABLE 0x503f0010u  // both halts, every pipe reset, MEC_INVALIDATE_ICACHE
#define RLC_ENABLE_F32 0x1u
#define SAFE_MODE_CMD 0x1u
#define SAFE_MODE_ENTER 0x3u
#define GUI_IDLE_INTS 0x001c0000u  // CP_INT_CNTL_RING0: CMP_BUSY, CNTX_BUSY, CNTX_EMPTY
#define GFX_INDEX_INSTANCE_BCAST 0x40000000u
#define GFX_INDEX_ALL 0xe0000000u  // broadcast to every SE, SH and instance
#define SQ_CMD_KILL_ALL 0x13u      // KILL, broadcast, VMID 0
#define SERDES_NONCU_MASK 0x000dffffu
#define GPM_STAT_RLC_BUSY 0x1u
#define WPTR_POLL_EN 0x80000000u
#define PQ_STATUS_DOORBELL_ENABLE 0x2u
#define DOORBELL_EN (1u << 30)
#define EOP_RPTR_INIT_FETCHER (1u << 31)
#define PERSISTENT_STATE_DEFAULT 0x0be05301u
#define VM_L2_INVALIDATE_ALL 0x3u

// psp_gfx_if.h, amdgpu_psp.h
#define PSP_RING_KM (2u << 16)
#define PSP_DESTROY_RINGS 0x00030000u
#define PSP_READY 0x80000000u
#define GFX_CMD_ID_SETUP_TMR 0x5u
#define GFX_CMD_ID_LOAD_IP_FW 0x6u
#define GFX_CMD_ID_DESTROY_TMR 0x7u
#define GFX_CMD_ID_SRIOV_SPATIAL_PART 0x27u
#define PSP_RING_BYTES 0x1000u
#define PSP_FRAME_DW 16u
#define CMD_RESP_STATUS 864u

// amdgpu_vm.h
#define PTE_VALID (1ull << 0)
#define PTE_SNOOPED (1ull << 2)
#define PTE_RWX (7ull << 4)
#define PTE_FRAG(x) ((uint64_t)(x) << 7)
#define PDE_PTE (1ull << 54)
#define PTE_MTYPE_RW (1ull << 57)

// struct v9_mqd dwords, v9_structs.h; the HQD registers follow from dword 128
#define MQD_HEADER 0xc0310800u
#define MQ_COMPUTE_PIPELINESTAT_ENABLE 11
#define MQ_STATIC_THREAD_MGMT_SE0 23
#define MQ_STATIC_THREAD_MGMT_SE1 24
#define MQ_STATIC_THREAD_MGMT_SE2 26
#define MQ_STATIC_THREAD_MGMT_SE3 27
#define MQ_LOGIC_XCC_ID 39
#define MQ_RESTART_CG_TG_ID 40
#define MQ_TG_CHUNK_SIZE 41
#define MQ_RESTORE_TG_CHUNK_SIZE 42
#define MQ_MQD_STRIDE 226
#define MQ_HQD(reg) (128 + (reg) - CP_MQD_BASE_ADDR)

// the queue: ME1 pipe 0 queue 0, amdgpu's first compute ring
#define QUEUE_SEL (1u << 2)
#define DOORBELL_INDEX 0x10u  // AMDGPU_DOORBELL_LAYOUT1_MEC_RING_START, 64-bit doorbells

// ---- VRAM layout ----
#define WIN_OFF (8 * GIB)  // PSP ring, MQDs, firmware, parameter page, page table
#define WIN_BYTES (8u << 20)
#define OFF_PSP_RING 0x0000u
#define OFF_PSP_CMD 0x1000u
#define OFF_PSP_FENCE 0x2000u
#define OFF_PARAM 0xf000u
#define XCC_BLOCK 0x8000u
#define OFF_MQD(k) (0x10000u + XCC_BLOCK * (uint32_t)(k))
#define OFF_EOP(k) (OFF_MQD(k) + 0x1000u)
#define OFF_FW 0x100000u
#define OFF_PT 0x400000u
#define UC_OFF (9 * GIB)  // uncached heap: ring, amd_queue_t, signal, then the runtime's buffers
#define UC_BYTES (2 * GIB)
#define RING_BYTES 0x10000000u  // 4M packets, as KFD_RING_SIZE
#define RING_PKTS (RING_BYTES / 64)
#define UC_QUEUE RING_BYTES
#define UC_SIGNAL (RING_BYTES + 0x10000u)
#define UC_FIRST (RING_BYTES + 0x20000u)
#define DATA_OFF (16 * GIB)  // data heap, mapped by the page table
#define DATA_BYTES (64 * GIB)
#define DATA_VA 0x1000000000ull
#define PIECE (16 * GIB)  // NPS2: of the data heap, from DATA_OFF and from HALF_OFF in turn
#define HALF_OFF (144 * GIB)

// amd_queue_t (amd_hsa_queue.h) and AQL (hsa.h)
#define AQ_BASE 8
#define AQ_SIZE 24
#define AQ_WRITE_ID 56
#define AQ_READ_ID 128
#define AQ_READ_ID_OFFSET 136
#define AQ_PROPERTIES 180
#define AQL_BARRIER_AND_SYS 0x1503u

// parameter page and descriptors: arch/gfx950/runtime/baremetal.inc
#define BM_MAGIC 0x3035394d42534c50ull  // "PLSBM950"
#define BM_FD 100                       // resource0, resource0_wc, resource2, resource5

static int bar_fd[4];
static const char *const bar_name[4] = {"resource0", "resource0_wc", "resource2", "resource5"};
static volatile uint32_t *regs;
static volatile uint8_t *win, *uc, *doorbells;
static uint64_t vram_mc, win_mc, uc_mc;
static int nps;  // NPS1 or NPS2
static uint64_t mp0, mp1, nbio, gc0[NXCC], gc1[NXCC];
static unsigned num_se, num_sh;  // per XCC
static uint32_t psp_fence;
static uint64_t written;  // AQL packets

static uint32_t rreg(uint64_t dw) { return regs[dw]; }
static void wreg(uint64_t dw, uint32_t v) { regs[dw] = v; }
static uint32_t r32(volatile uint8_t *p, uint32_t off) { return *(volatile uint32_t *)(p + off); }
static void w32(volatile uint8_t *p, uint32_t off, uint32_t v) { *(volatile uint32_t *)(p + off) = v; }
static uint64_t r64(volatile uint8_t *p, uint32_t off) { return *(volatile uint64_t *)(p + off); }
static void w64(volatile uint8_t *p, uint32_t off, uint64_t v) { *(volatile uint64_t *)(p + off) = v; }
static uint32_t rd16(const uint8_t *p) { return p[0] | p[1] << 8; }
static uint32_t rd32(const uint8_t *p) { return rd16(p) | rd16(p + 2) << 16; }
static void sfence(void) { __asm__ volatile("sfence" ::: "memory"); }

static double now_ms(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec * 1e3 + ts.tv_nsec * 1e-6;
}

// polls until (register & mask) == want; 0, or -1 after ms milliseconds
static int wait_reg(uint64_t reg, uint32_t mask, uint32_t want, double ms) {
    double t0 = now_ms();
    do {
        if ((rreg(reg) & mask) == want)
            return 0;
        usleep(10);
    } while (now_ms() - t0 < ms);
    return -1;
}

// amdgpu_hdp_generic_flush: CPU writes to VRAM pass the HDP
static void hdp_flush(void) {
    sfence();
    wreg(MMIO_REG_HOLE_OFFSET / 4, 0);
    (void)rreg(nbio + RCC_CONFIG_MEMSIZE);
}

static void select_queue(int k, uint32_t sel) { wreg(gc0[k] + GRBM_GFX_CNTL, sel); }

// ---- BARs, register bases (IP discovery table), VRAM address ----

static uint64_t ip_base(const uint8_t *b, unsigned hw, unsigned instance, unsigned segment) {
    const uint8_t *ih = b + rd16(b + (rd16(b + 4) == 2 ? 16 : 12));
    const uint8_t *die = b + rd16(ih + 16), *ip = die + 4, *end = b + 0x10000;
    int wide = rd16(ih + 4) >= 4 && (ih[14 + 16 * 4] & 1);
    for (unsigned j = 0; j < rd16(die + 2) && ip + 8 < end; j++) {
        unsigned n = ip[3];
        const uint8_t *base = ip + 8 + segment * (wide ? 8 : 4);
        if (rd16(ip) == hw && ip[2] == instance && segment < n)
            return rd32(base);
        ip += 8 + n * (wide ? 8 : 4);
    }
    return UINT64_MAX / 8;
}

static void *map_bar(int bar, uint64_t offset, uint64_t bytes, int prot) {
    void *p = mmap(NULL, bytes, prot, MAP_SHARED, bar_fd[bar], offset);
    if (p == MAP_FAILED) {
        printf("mmap %s: %s\n", bar_name[bar], strerror(errno));
        exit(1);
    }
    return p;
}

static int setup(const char *dev, int writable) {
    enum { HW_MP1 = 1, HW_GC = 11, HW_NBIF = 108, HW_MP0 = 255 };
    int prot = PROT_READ | (writable ? PROT_WRITE : 0);
    for (int i = 0; i < 4; i++) {
        char path[512];
        snprintf(path, sizeof(path), "%s/%s", dev, bar_name[i]);
        bar_fd[i] = open(path, (writable ? O_RDWR : O_RDONLY) | O_CLOEXEC);
        if (bar_fd[i] < 0) {
            printf("open %s: %s\n", path, strerror(errno));
            return 1;
        }
    }
    struct stat st;
    if (fstat(bar_fd[3], &st) || st.st_size != 2 << 20 || fstat(bar_fd[0], &st)) {
        printf("%s: unexpected BAR sizes\n", dev);
        return 1;
    }
    regs = map_bar(3, 0, 2 << 20, prot);
    uint64_t vram = (uint64_t)rreg(0xde3) << 20;  // RCC_CONFIG_MEMSIZE
    if (!vram || vram > (uint64_t)st.st_size || vram < DATA_OFF + DATA_BYTES + 8 * GIB) {
        printf("VRAM size 0x%llx: unreadable, larger than its BAR or too small\n", (unsigned long long)vram);
        return 1;
    }

    static uint8_t b[0x10000];  // the discovery binary: the last 64 KiB of VRAM
    volatile uint32_t *d = map_bar(0, vram - sizeof(b), sizeof(b), PROT_READ);
    for (size_t i = 0; i < sizeof(b) / 4; i++)
        ((uint32_t *)b)[i] = d[i];
    munmap((void *)d, sizeof(b));
    const uint8_t *tables = b + (rd16(b + 4) == 2 ? 16 : 12), *gc = b + rd16(tables + 8);
    if (rd32(b) != 0x28211407u || rd32(b + rd16(tables)) != 0x53445049u) {
        printf("no IP discovery table\n");
        return 1;
    }
    mp0 = ip_base(b, HW_MP0, 0, 0);
    mp1 = ip_base(b, HW_MP1, 0, 0);
    nbio = ip_base(b, HW_NBIF, 0, 2);
    int bad = mp0 + C2PMSG_81 >= 1u << 19 || mp1 + SMU_RESPONSE >= 1u << 19 || nbio + RCC_CONFIG_MEMSIZE != 0xde3;
    for (int k = 0; k < NXCC; k++) {
        gc0[k] = ip_base(b, HW_GC, k, 0);
        gc1[k] = ip_base(b, HW_GC, k, 1);
        bad |= gc0[k] + CP_HQD_AQL_DISPATCH_ID_HI >= 1u << 19 || gc1[k] + RLC_SERDES_NONCU_MASTER_BUSY >= 1u << 19;
    }
    // amdgpu_discovery_get_gfx_info: gc_num_se and gc_num_sh_per_se / gc_num_sa_per_se
    num_se = rd32(gc + 12);
    num_sh = rd16(gc + 4) == 2 ? rd32(gc + 20) : rd32(gc + 12 + 4 * 16);
    if (bad || num_se < 1 || num_se > 8 || num_sh < 1 || num_sh > 4) {
        printf("not an 8-XCC gfx950, or an unknown discovery table\n");
        return 1;
    }

    nps = ffs(rreg(nbio + PARTITION_MEM_STATUS) >> 4 & 0xff);  // nbio_v7_9_get_memory_partition_mode
    if (nps != 1 && nps != 2) {
        printf("memory partition mode %d is not handled\n", nps);
        return 1;
    }

    // gmc_v9_0_vram_gtt_location
    uint32_t lfb = rreg(gc0[0] + MC_VM_XGMI_LFB_CNTL);
    uint64_t segment = (uint64_t)(rreg(gc0[0] + MC_VM_XGMI_LFB_SIZE) & 0x1ffff) << 24;
    vram_mc = (uint64_t)(rreg(gc0[0] + MC_VM_FB_LOCATION_BASE) & 0xffffff) << 24;
    if (lfb >> 4 & 0xf)
        vram_mc += (lfb & 0xf) * segment;
    return 0;
}

// ---- state file: what amdgpu's unload changes and the start needs ----

static const struct {
    const char *name;
    uint32_t off;
} saved[3] = {
    {"MC_VM_MX_L1_TLB_CNTL", MC_VM_MX_L1_TLB_CNTL},
    {"VM_L2_CNTL", VM_L2_CNTL},
    {"VM_L2_CNTL3", VM_L2_CNTL3},
};
static uint32_t gfxhub[NXCC][3], doorbell_aper;

static int state_save(const char *path) {
    FILE *f = fopen(path, "w");
    if (!f) {
        printf("open %s: %s\n", path, strerror(errno));
        return 1;
    }
    fprintf(f, "RCC_DOORBELL_APER_EN 0 0x%08x\n", rreg(nbio + RCC_DOORBELL_APER_EN));
    for (int k = 0; k < NXCC; k++)
        for (int i = 0; i < 3; i++)
            fprintf(f, "%s %d 0x%08x\n", saved[i].name, k, rreg(gc0[k] + saved[i].off));
    if (fclose(f)) {
        printf("write %s: %s\n", path, strerror(errno));
        return 1;
    }
    return 0;
}

// 0 if the file has every value and they are those of a loaded amdgpu (TLB, L2 and doorbells on)
static int state_load(const char *path) {
    FILE *f = fopen(path, "r");
    char name[64];
    unsigned k, v, n = 0;
    while (f && fscanf(f, "%63s %u %x", name, &k, &v) == 3) {
        if (!strcmp(name, "RCC_DOORBELL_APER_EN"))
            doorbell_aper = v;
        for (int i = 0; i < 3 && k < NXCC; i++)
            if (!strcmp(name, saved[i].name)) {
                gfxhub[k][i] = v;
                n += i == 2 || (v & 1);
            }
    }
    if (f)
        fclose(f);
    return n == 3 * NXCC && (doorbell_aper & 1) ? 0 : -1;
}

// ---- registers the start changes: read first, written back at the end ----

enum { GC0, GC1, HQD };  // HQD: GC segment 0 with the queue selected
static struct {
    uint32_t off;
    int where;
    int loose;  // amdgpu's next queue load rewrites it: a difference is not an error
    uint32_t start[NXCC];
} undo[] = {
    {CP_HQD_ACTIVE, HQD, 0, {0}},
    {CP_MQD_BASE_ADDR, HQD, 0, {0}},
    {CP_MQD_BASE_ADDR_HI, HQD, 0, {0}},
    {CP_MQD_CONTROL, HQD, 0, {0}},
    {CP_HQD_VMID, HQD, 0, {0}},
    {CP_HQD_PQ_BASE, HQD, 0, {0}},
    {CP_HQD_PQ_BASE_HI, HQD, 0, {0}},
    {CP_HQD_PQ_CONTROL, HQD, 0, {0}},
    {CP_HQD_PQ_RPTR_REPORT_ADDR, HQD, 0, {0}},
    {CP_HQD_PQ_RPTR_REPORT_ADDR_HI, HQD, 0, {0}},
    {CP_HQD_PQ_WPTR_POLL_ADDR, HQD, 0, {0}},
    {CP_HQD_PQ_WPTR_POLL_ADDR_HI, HQD, 0, {0}},
    {CP_HQD_EOP_BASE_ADDR, HQD, 0, {0}},
    {CP_HQD_EOP_BASE_ADDR_HI, HQD, 0, {0}},
    {CP_HQD_EOP_CONTROL, HQD, 0, {0}},
    {CP_HQD_AQL_CONTROL, HQD, 1, {0}},
    {CP_HQD_HQ_STATUS0, HQD, 1, {0}},
    {CP_HQD_QUANTUM, HQD, 1, {0}},
    {CP_HQD_PIPE_PRIORITY, HQD, 1, {0}},
    {CP_HQD_QUEUE_PRIORITY, HQD, 1, {0}},
    {VM_CONTEXT0_CNTL, GC0, 0, {0}},
    {VM_CONTEXT0_PAGE_TABLE_BASE_ADDR_LO32, GC0, 0, {0}},
    {VM_CONTEXT0_PAGE_TABLE_BASE_ADDR_HI32, GC0, 0, {0}},
    {VM_CONTEXT0_PAGE_TABLE_START_ADDR_LO32, GC0, 0, {0}},
    {VM_CONTEXT0_PAGE_TABLE_START_ADDR_HI32, GC0, 0, {0}},
    {VM_CONTEXT0_PAGE_TABLE_END_ADDR_LO32, GC0, 0, {0}},
    {VM_CONTEXT0_PAGE_TABLE_END_ADDR_HI32, GC0, 0, {0}},
    {SH_MEM_CONFIG, GC0, 0, {0}},
    {MC_VM_MX_L1_TLB_CNTL, GC0, 0, {0}},
    {VM_L2_CNTL, GC0, 0, {0}},
    {VM_L2_CNTL3, GC0, 0, {0}},
    {CP_MEC_CNTL, GC0, 0, {0}},
    {CP_MEC_DOORBELL_RANGE_LOWER, GC0, 0, {0}},
    {CP_MEC_DOORBELL_RANGE_UPPER, GC0, 0, {0}},
    {CP_PQ_WPTR_POLL_CNTL, GC0, 0, {0}},
    {CP_PQ_STATUS, GC0, 0, {0}},
    {CP_INT_CNTL_RING0, GC0, 0, {0}},
    {RLC_CNTL, GC1, 0, {0}},
    {RLC_CGCG_CGLS_CTRL, GC1, 0, {0}},
    {GRBM_GFX_INDEX, GC1, 0, {0}},
};
#define NUNDO (sizeof(undo) / sizeof(undo[0]))
static uint32_t select_start[NXCC], doorbell_aper_start;

static uint64_t undo_reg(size_t i, int k) { return (undo[i].where == GC1 ? gc1 : gc0)[k] + undo[i].off; }

static void undo_take(void) {
    for (int k = 0; k < NXCC; k++) {
        select_start[k] = rreg(gc0[k] + GRBM_GFX_CNTL);
        for (size_t i = 0; i < NUNDO; i++) {
            select_queue(k, undo[i].where == HQD ? QUEUE_SEL : 0);
            undo[i].start[k] = rreg(undo_reg(i, k));
        }
        select_queue(k, select_start[k]);
    }
    doorbell_aper_start = rreg(nbio + RCC_DOORBELL_APER_EN);
}

static uint32_t at_start(int k, int where, uint32_t off) {
    for (size_t i = 0; i < NUNDO; i++)
        if (undo[i].off == off && undo[i].where == where)
            return undo[i].start[k];
    abort();
}

// returns how many registers did not take their old value
static int undo_restore(void) {
    int left = 0;
    for (int k = 0; k < NXCC; k++) {
        for (size_t i = 0; i < NUNDO; i++) {
            uint64_t r = undo_reg(i, k);
            uint32_t want = undo[i].start[k];
            select_queue(k, undo[i].where == HQD ? QUEUE_SEL : 0);
            if (rreg(r) != want)
                wreg(r, want);
            if (rreg(r) != want && !undo[i].loose) {
                printf("XCC %d register 0x%x: 0x%08x, at the start 0x%08x\n", k, undo[i].off, rreg(r), want);
                left++;
            }
        }
        select_queue(k, select_start[k]);
    }
    wreg(nbio + RCC_DOORBELL_APER_EN, doorbell_aper_start);
    return left;
}

// ---- firmware ----

struct image {
    const char *name;
    uint32_t type;  // enum psp_gfx_fw_type
    const uint8_t *data;
    uint32_t bytes, off;
};
static struct image images[8];
static int nimages;

static const uint8_t *read_firmware(const char *dir, const char *name, size_t *len, uint32_t header) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s", dir, name);
    int fd = open(path, O_RDONLY | O_CLOEXEC);
    struct stat st;
    const uint8_t *b = fd < 0 || fstat(fd, &st) || st.st_size < header
                           ? MAP_FAILED
                           : mmap(NULL, st.st_size, PROT_READ, MAP_PRIVATE, fd, 0);
    // amdgpu_ucode_validate
    if (b == MAP_FAILED || rd32(b) != st.st_size || rd32(b + 4) < header ||
        (uint64_t)rd32(b + 24) + rd32(b + 20) > (uint64_t)st.st_size) {
        printf("%s: missing or not a firmware file\n", path);
        return NULL;
    }
    close(fd);
    *len = st.st_size;
    return b;
}

static int add_image(const char *name, uint32_t type, const uint8_t *b, size_t len, uint64_t start, uint32_t bytes) {
    if (start + bytes > len)
        return -1;
    if (!bytes)
        return 0;
    struct image *p = &images[nimages];
    uint32_t off = nimages ? (p[-1].off + p[-1].bytes + 0xfffu) & ~0xfffu : OFF_FW;
    *p = (struct image){name, type, b + start, bytes, off};
    nimages++;
    return off + bytes > OFF_PT ? -1 : 0;
}

// the images amdgpu loads for gfx_v9_4_3 through the PSP, in its order: amdgpu_ucode_init_single_fw,
// amdgpu_gfx_rlc_init_microcode_v2_{0,1,2}
static int load_firmware(const char *dir) {
    size_t ml, rl;
    const uint8_t *m = read_firmware(dir, "gc_9_5_0_mec.bin", &ml, 44);
    const uint8_t *r = read_firmware(dir, "gc_9_5_0_rlc.bin", &rl, 104);
    if (!m || !r)
        return -1;
    uint32_t code = rd32(m + 24), jt = rd32(m + 36) * 4, jt_bytes = rd32(m + 40) * 4;
    uint32_t minor = rd16(r + 10);
    if (rd16(r + 8) != 2 || minor > 2 || rd32(r + 4) < (minor ? 140 + 16 * minor : 104)) {
        printf("RLC firmware header v%u.%u is not handled\n", rd16(r + 8), minor);
        return -1;
    }
    int bad = add_image("MEC", 4, m, ml, code, rd32(m + 20) - jt_bytes);
    bad |= add_image("MEC jump table", 5, m, ml, (uint64_t)code + jt, jt_bytes);
    if (minor >= 1) {
        bad |= add_image("RLC SRM control", 22, r, rl, rd32(r + 120), rd32(r + 116));
        bad |= add_image("RLC GPM memory", 20, r, rl, rd32(r + 136), rd32(r + 132));
        bad |= add_image("RLC SRM memory", 21, r, rl, rd32(r + 152), rd32(r + 148));
    }
    if (minor >= 2) {
        bad |= add_image("RLC IRAM", 26, r, rl, rd32(r + 160), rd32(r + 156));
        bad |= add_image("RLC DRAM", 48, r, rl, rd32(r + 168), rd32(r + 164));
    }
    bad |= add_image("RLC", 8, r, rl, rd32(r + 24), rd32(r + 20));
    if (bad)
        printf("firmware images outside their file or the window\n");
    return bad;
}

// copies the images to the window; -1 if they do not read back
static int stage_firmware(void) {
    int bad = 0;
    for (int pass = 0; pass < 2; pass++) {
        for (int i = 0; i < nimages; i++)
            for (uint32_t o = 0; o < images[i].bytes; o += 4) {
                uint32_t v = 0, n = images[i].bytes - o;
                memcpy(&v, images[i].data + o, n < 4 ? n : 4);
                if (!pass)
                    w32(win, images[i].off + o, v);
                else
                    bad |= r32(win, images[i].off + o) != v;
            }
        hdp_flush();
    }
    return bad ? -1 : 0;
}

// ---- PSP and SMU ----

static int psp_wait(uint32_t mask) {
    usleep(20000);
    return wait_reg(mp0 + C2PMSG_64, mask, PSP_READY, 2000);
}

// psp_cmd_submit_buf, psp_ring_cmd_submit
static int psp_command(const char *name, uint32_t id, const uint32_t *arg, unsigned n) {
    uint64_t cmd = win_mc + OFF_PSP_CMD, fence = win_mc + OFF_PSP_FENCE;
    uint32_t ring_dw = PSP_RING_BYTES / 4, wptr = rreg(mp0 + C2PMSG_67) % ring_dw, f = OFF_PSP_RING + 4 * wptr;
    for (uint32_t o = 0; o < 1024; o += 4)
        w32(win, OFF_PSP_CMD + o, 0);
    w32(win, OFF_PSP_CMD + 8, id);
    for (unsigned i = 0; i < n; i++)
        w32(win, OFF_PSP_CMD + 28 + 4 * i, arg[i]);
    w32(win, OFF_PSP_FENCE, 0);
    for (uint32_t o = 0; o < 4 * PSP_FRAME_DW; o += 4)
        w32(win, f + o, 0);
    w64(win, f, cmd);
    w32(win, f + 12, (uint32_t)fence);
    w32(win, f + 16, (uint32_t)(fence >> 32));
    w32(win, f + 20, ++psp_fence);
    hdp_flush();
    wreg(mp0 + C2PMSG_67, (wptr + PSP_FRAME_DW) % ring_dw);
    double t0 = now_ms();
    while (r32(win, OFF_PSP_FENCE) != psp_fence && now_ms() - t0 < 3000)
        usleep(50);
    uint32_t done = r32(win, OFF_PSP_FENCE) == psp_fence, status = r32(win, OFF_PSP_CMD + CMD_RESP_STATUS);
    if (done && !status)
        return 0;
    printf("PSP command %s: %s, status 0x%x\n", name, done ? "answered" : "no answer", status);
    return -1;
}

static int psp_ring_up, psp_tmr_up;

// psp_spatial_partition: n compute partitions; every XCC then knows how many XCCs its partition has
static int partition(uint32_t n) {
    if (psp_command("SRIOV_SPATIAL_PART", GFX_CMD_ID_SRIOV_SPATIAL_PART, &n, 1))
        return -1;
    int bad = 0;
    for (int k = 0; k < NXCC; k++)
        bad |= (rreg(gc1[k] + CP_HYP_XCP_CTL) >> 3 & 0xf) != NXCC / n;
    if (bad)
        printf("the GPU does not have %u partitions: CP_HYP_XCP_CTL 0x%x\n", n, rreg(gc1[0] + CP_HYP_XCP_CTL));
    return -bad;
}

static uint32_t partitions_start;  // 0: not changed

// psp_v13_0_ring_create, psp_tmr_load, psp_load_non_psp_fw
static int psp_start(void) {
    uint64_t ring = win_mc + OFF_PSP_RING;
    psp_ring_up = 1;
    wreg(mp0 + C2PMSG_69, (uint32_t)ring);
    wreg(mp0 + C2PMSG_70, (uint32_t)(ring >> 32));
    wreg(mp0 + C2PMSG_71, PSP_RING_BYTES);
    wreg(mp0 + C2PMSG_64, PSP_RING_KM);
    if (psp_wait(0x8000ffffu)) {
        printf("PSP ring: C2PMSG_64 0x%08x\n", rreg(mp0 + C2PMSG_64));
        return -1;
    }
    uint32_t tmr[6] = {0, 0, 0, 2 /* virt_phy_addr */, 0, 0};
    if (psp_command("SETUP_TMR", GFX_CMD_ID_SETUP_TMR, tmr, 6))
        return -1;
    psp_tmr_up = 1;
    for (int i = 0; i < nimages; i++) {
        uint64_t a = win_mc + images[i].off;
        uint32_t arg[4] = {(uint32_t)a, (uint32_t)(a >> 32), images[i].bytes, images[i].type};
        if (psp_command(images[i].name, GFX_CMD_ID_LOAD_IP_FW, arg, 4))
            return -1;
    }
    uint32_t xccs = rreg(gc1[0] + CP_HYP_XCP_CTL) >> 3 & 0xf;
    if (xccs == NXCC)
        return 0;
    if (nps == 1 || !xccs) {
        printf("%u XCCs in a compute partition: not in SPX mode\n", xccs);
        return -1;
    }
    partitions_start = NXCC / xccs;
    return partition(1);
}

// psp_hw_fini: psp_tmr_terminate, psp_v13_0_ring_stop
static int psp_stop(void) {
    int bad = 0;
    if (partitions_start)
        bad |= partition(partitions_start);
    if (psp_tmr_up)
        bad |= psp_command("DESTROY_TMR", GFX_CMD_ID_DESTROY_TMR, NULL, 0);
    if (psp_ring_up) {
        wreg(mp0 + C2PMSG_64, PSP_DESTROY_RINGS);
        bad |= psp_wait(PSP_READY);
    }
    return bad;
}

// smu_cmn_send_smc_msg_with_param; 0 if the SMU answered OK
static int smu_message(uint32_t message) {
    uint32_t response = 0;
    for (int sent = 0; sent < 2; sent++) {  // the message before this one must have its answer first
        double t0 = now_ms();
        while (!(response = rreg(mp1 + SMU_RESPONSE)) && now_ms() - t0 < 5000)
            usleep(10);
        if (!response || sent)
            break;
        wreg(mp1 + SMU_RESPONSE, 0);
        wreg(mp1 + SMU_ARGUMENT, 0);
        wreg(mp1 + SMU_MESSAGE, message);
    }
    if (response == 1)
        return 0;
    printf("SMU message 0x%x: response 0x%x\n", rreg(mp1 + SMU_MESSAGE), response);
    return -1;
}

// ---- GFXHUB, page table, RLC ----

// VRAM offset of GiB g of the data heap
static uint64_t data_off(uint64_t g) {
    uint64_t n = PIECE / GIB;
    return nps == 1 ? DATA_OFF + g * GIB : (g / n % 2 ? HALF_OFF : DATA_OFF) + (g / n / 2 * n + g % n) * GIB;
}

// One level: entry g maps GiB g of the data heap (PDB1 entries with the PTE bit). PTE_FRAG does not help
// the L2 TLB, it holds pages of the size that the level gives.
static void page_table_build(void) {
    uint64_t fb_base = (uint64_t)(rreg(gc0[0] + MC_VM_FB_LOCATION_BASE) & 0xffffff) << 24;
    uint64_t fb_off = (uint64_t)(rreg(gc0[0] + MC_VM_FB_OFFSET) & 0xffffff) << 24;
    uint64_t pa = fb_off + vram_mc - fb_base;  // amdgpu_gmc_vram_mc2pa
    uint64_t flags = PTE_VALID | PTE_SNOOPED | PTE_RWX | PTE_FRAG(18) | PDE_PTE | (nps == 1 ? PTE_MTYPE_RW : 0 /* NC */);
    for (uint32_t g = 0; g < DATA_BYTES / GIB; g++)
        w64(win, OFF_PT + 8 * g, (pa + data_off(g)) | flags);
    hdp_flush();
    uint64_t pd = (pa + WIN_OFF + OFF_PT) | PTE_VALID, end = DATA_VA + DATA_BYTES - 1;
    for (int k = 0; k < NXCC; k++) {
        wreg(gc0[k] + VM_CONTEXT0_PAGE_TABLE_BASE_ADDR_LO32, (uint32_t)pd);
        wreg(gc0[k] + VM_CONTEXT0_PAGE_TABLE_BASE_ADDR_HI32, (uint32_t)(pd >> 32));
        wreg(gc0[k] + VM_CONTEXT0_PAGE_TABLE_START_ADDR_LO32, (uint32_t)(DATA_VA >> 12));
        wreg(gc0[k] + VM_CONTEXT0_PAGE_TABLE_START_ADDR_HI32, (uint32_t)(DATA_VA >> 44));
        wreg(gc0[k] + VM_CONTEXT0_PAGE_TABLE_END_ADDR_LO32, (uint32_t)(end >> 12));
        wreg(gc0[k] + VM_CONTEXT0_PAGE_TABLE_END_ADDR_HI32, (uint32_t)(end >> 44));
    }
}

// gfxhub_v1_2_xcc_init_tlb_regs, _init_cache_regs, _enable_system_domain with amdgpu's values, then a
// TLB flush of VMID 0
static int gfxhub_start(int k) {
    uint64_t g = gc0[k];
    wreg(g + MC_VM_MX_L1_TLB_CNTL, gfxhub[k][0]);
    wreg(g + VM_L2_CNTL, gfxhub[k][1]);
    wreg(g + VM_L2_CNTL2, rreg(g + VM_L2_CNTL2) | VM_L2_INVALIDATE_ALL);
    wreg(g + VM_L2_CNTL3, gfxhub[k][2]);
    wreg(g + VM_CONTEXT0_CNTL, (rreg(g + VM_CONTEXT0_CNTL) & ~0xffu) | 2u << 1 /* PAGE_TABLE_DEPTH */ | 1u);
    wreg(g + SH_MEM_CONFIG, rreg(g + SH_MEM_CONFIG) | 3u << 3 /* SH_MEM_ALIGNMENT_MODE_UNALIGNED */);
    wreg(g + VM_INVALIDATE_ENG0_ADDR_RANGE_LO32, 0xffffffffu);
    wreg(g + VM_INVALIDATE_ENG0_ADDR_RANGE_HI32, 0x1fu);
    wreg(g + VM_INVALIDATE_ENG0_REQ, 1u | 0x1fu << 18);
    if (!wait_reg(g + VM_INVALIDATE_ENG0_ACK, 1, 1, 100))
        return 0;
    printf("XCC %d: the TLB flush was not acknowledged\n", k);
    return -1;
}

// gfx_v9_4_3_xcc_set_safe_mode, gfx_v9_4_3_xcc_unset_safe_mode around a clock gating change
static int set_clock_gating(int k, uint32_t v) {
    wreg(gc1[k] + RLC_SAFE_MODE, SAFE_MODE_ENTER);
    int bad = wait_reg(gc1[k] + RLC_SAFE_MODE, SAFE_MODE_CMD, 0, 100);
    wreg(gc1[k] + RLC_CGCG_CGLS_CTRL, v);
    wreg(gc1[k] + RLC_SAFE_MODE, SAFE_MODE_CMD);
    return bad | wait_reg(gc1[k] + RLC_SAFE_MODE, SAFE_MODE_CMD, 0, 100);
}

// gfx_v9_4_3_xcc_rlc_stop with gfx_v9_4_3_xcc_wait_for_rlc_serdes
static int rlc_stop(int k) {
    int bad = 0;
    wreg(gc1[k] + RLC_CNTL, rreg(gc1[k] + RLC_CNTL) & ~RLC_ENABLE_F32);
    uint32_t ints = rreg(gc0[k] + CP_INT_CNTL_RING0);
    if (ints & GUI_IDLE_INTS)
        wreg(gc0[k] + CP_INT_CNTL_RING0, ints & ~GUI_IDLE_INTS);
    for (unsigned se = 0; se < num_se; se++)
        for (unsigned sh = 0; sh < num_sh; sh++) {
            wreg(gc1[k] + GRBM_GFX_INDEX, GFX_INDEX_INSTANCE_BCAST | se << 16 | sh << 8);
            bad |= wait_reg(gc1[k] + RLC_SERDES_CU_MASTER_BUSY, 0xffffffffu, 0, 100);
        }
    wreg(gc1[k] + GRBM_GFX_INDEX, at_start(k, GC1, GRBM_GFX_INDEX));
    bad |= wait_reg(gc1[k] + RLC_SERDES_NONCU_MASTER_BUSY, SERDES_NONCU_MASK, 0, 100);
    if (bad)
        printf("XCC %d: the RLC serdes did not go idle\n", k);
    return bad;
}

// gfx_v9_4_3_xcc_rlc_resume with PSP loading; clock gating stays off
static void rlc_start(int k) {
    rlc_stop(k);
    usleep(50);
    wreg(gc1[k] + RLC_CNTL, rreg(gc1[k] + RLC_CNTL) | RLC_ENABLE_F32);
    usleep(50);
    set_clock_gating(k, 0);
}

// ---- the AQL queue ----

static void mec_enable(int k, int on) {  // gfx_v9_4_3_xcc_cp_compute_enable
    wreg(gc0[k] + CP_MEC_CNTL, on ? 0 : MEC_DISABLE);
    usleep(50);
}

static void mqd(int k, unsigned dword, uint32_t v) { w32(win, OFF_MQD(k) + 4 * dword, v); }

static void mqd64(int k, unsigned reg, uint64_t v) {
    mqd(k, MQ_HQD(reg), (uint32_t)v);
    mqd(k, MQ_HQD(reg) + 1, (uint32_t)(v >> 32));
}

// init_mqd, init_mqd_v9_4_3 and update_mqd of KFD for logical XCC k. VMID 0 needs PRIV_STATE and
// KMD_QUEUE, as init_mqd_hiq sets them.
static void mqd_build(int k) {
    for (uint32_t o = 0; o < 0x2000u; o += 4)  // with the EOP buffer behind it
        w32(win, OFF_MQD(k) + o, 0);
    mqd(k, 0, MQD_HEADER);
    mqd(k, MQ_COMPUTE_PIPELINESTAT_ENABLE, 1);
    mqd(k, MQ_STATIC_THREAD_MGMT_SE0, 0xffffffffu);
    mqd(k, MQ_STATIC_THREAD_MGMT_SE1, 0xffffffffu);
    mqd(k, MQ_STATIC_THREAD_MGMT_SE2, 0xffffffffu);
    mqd(k, MQ_STATIC_THREAD_MGMT_SE3, 0xffffffffu);
    mqd(k, MQ_LOGIC_XCC_ID, (uint32_t)k);
    mqd(k, MQ_RESTART_CG_TG_ID, 0xffffffffu);
    mqd(k, MQ_TG_CHUNK_SIZE, 1);
    mqd(k, MQ_RESTORE_TG_CHUNK_SIZE, 0xffffffffu);
    mqd(k, MQ_MQD_STRIDE, XCC_BLOCK);
    mqd64(k, CP_MQD_BASE_ADDR, win_mc + OFF_MQD(k));
    mqd(k, MQ_HQD(CP_HQD_PERSISTENT_STATE), 1u | 0x53u << 8);
    mqd(k, MQ_HQD(CP_HQD_PIPE_PRIORITY), 1);
    mqd(k, MQ_HQD(CP_HQD_QUEUE_PRIORITY), 7);
    mqd(k, MQ_HQD(CP_HQD_QUANTUM), 1u | 1u << 4 | 1u << 8);
    mqd64(k, CP_HQD_PQ_BASE, uc_mc >> 8);
    mqd64(k, CP_HQD_PQ_RPTR_REPORT_ADDR, uc_mc + UC_QUEUE + AQ_READ_ID);
    mqd64(k, CP_HQD_PQ_WPTR_POLL_ADDR, uc_mc + UC_QUEUE + AQ_WRITE_ID);
    mqd(k, MQ_HQD(CP_HQD_PQ_DOORBELL_CONTROL), DOORBELL_INDEX << 2 | 1u << 1 /* BIF_DROP */);
    mqd(k, MQ_HQD(CP_HQD_PQ_CONTROL),
        25u /* 2^26 dwords */ | 5u << 8 /* RPTR_BLOCK_SIZE */ | 1u << 14 /* QUEUE_FULL_EN */ |
            1u << 16 /* WPP_CLAMP_EN */ | 2u << 25 /* SLOT_BASED_WPTR */ |
            (k ? 1u << 27 : 0) /* NO_UPDATE_RPTR on all but the first */ | 1u << 28 /* UNORD_DISPATCH */ |
            1u << 30 /* PRIV_STATE */ | 1u << 31 /* KMD_QUEUE */);
    mqd(k, MQ_HQD(CP_HQD_IB_CONTROL), 3u << 20 | 1u << 23);
    mqd(k, MQ_HQD(CP_HQD_HQ_STATUS0), 1u << 14);
    mqd(k, MQ_HQD(CP_MQD_CONTROL), 1u << 8);
    mqd64(k, CP_HQD_EOP_BASE_ADDR, (win_mc + OFF_EOP(k)) >> 8);
    mqd(k, MQ_HQD(CP_HQD_EOP_CONTROL), 9);  // 2^10 dwords
    mqd(k, MQ_HQD(CP_HQD_AQL_CONTROL), 1);
}

// kgd_gfx_v9_4_3_hqd_load; the doorbell range of every XCC covers the one doorbell
static void hqd_load(int k) {
    uint64_t g = gc0[k], wptr = uc_mc + UC_QUEUE + AQ_WRITE_ID;
    select_queue(k, QUEUE_SEL);
    wreg(g + CP_MEC_DOORBELL_RANGE_LOWER, 0);
    wreg(g + CP_MEC_DOORBELL_RANGE_UPPER, 0xf8u);
    wreg(g + CP_PQ_WPTR_POLL_CNTL, rreg(g + CP_PQ_WPTR_POLL_CNTL) & ~WPTR_POLL_EN);
    for (uint32_t r = CP_MQD_BASE_ADDR; r <= CP_HQD_AQL_DISPATCH_ID_HI; r++)
        wreg(g + r, r32(win, OFF_MQD(k) + 4 * MQ_HQD(r)));
    wreg(g + CP_HQD_PQ_DOORBELL_CONTROL, r32(win, OFF_MQD(k) + 4 * MQ_HQD(CP_HQD_PQ_DOORBELL_CONTROL)) | DOORBELL_EN);
    wreg(g + CP_PQ_STATUS, rreg(g + CP_PQ_STATUS) | PQ_STATUS_DOORBELL_ENABLE);
    wreg(g + CP_HQD_PQ_WPTR_LO, 0);
    wreg(g + CP_HQD_PQ_WPTR_HI, 0);
    wreg(g + CP_HQD_PQ_WPTR_POLL_ADDR, (uint32_t)wptr);
    wreg(g + CP_HQD_PQ_WPTR_POLL_ADDR_HI, (uint32_t)(wptr >> 32));
    wreg(g + CP_PQ_WPTR_POLL_CNTL1, 1);
    wreg(g + CP_HQD_EOP_RPTR, EOP_RPTR_INIT_FETCHER);
    wreg(g + CP_HQD_ACTIVE, 1);
    select_queue(k, 0);
}

// an empty ring, the amd_queue_t fields the CP reads and the signal
static void ring_build(void) {
    for (uint32_t i = 0; i < RING_PKTS; i++) {
        w64(uc, 64 * i, 1);  // HSA_PACKET_TYPE_INVALID
        for (uint32_t o = 8; o < 64; o += 8)
            w64(uc, 64 * i + o, 0);
    }
    for (uint32_t o = RING_BYTES; o < UC_FIRST; o += 8)
        w64(uc, o, 0);
    w32(uc, UC_QUEUE + 4, 3);  // KERNEL_DISPATCH | AGENT_DISPATCH
    w64(uc, UC_QUEUE + AQ_BASE, uc_mc);
    w32(uc, UC_QUEUE + AQ_SIZE, RING_PKTS);
    w32(uc, UC_QUEUE + AQ_READ_ID_OFFSET, AQ_READ_ID);
    w32(uc, UC_QUEUE + AQ_PROPERTIES, 2);  // IS_PTR64
    hdp_flush();
}

// a barrier packet with system fences and a completion signal; 0 when it has completed
static int queue_barrier(double ms) {
    uint32_t p = 64 * (uint32_t)(written % RING_PKTS);
    w64(uc, UC_SIGNAL, 1);
    w64(uc, UC_SIGNAL + 8, 1);
    for (uint32_t o = 8; o < 56; o += 8)
        w64(uc, p + o, 0);
    w32(uc, p + 4, 0);
    w64(uc, p + 56, uc_mc + UC_SIGNAL);
    sfence();
    w32(uc, p, AQL_BARRIER_AND_SYS);
    sfence();
    w64(uc, UC_QUEUE + AQ_WRITE_ID, ++written);
    hdp_flush();
    *(volatile uint64_t *)(doorbells + 4 * DOORBELL_INDEX) = written - 1;
    double t0 = now_ms();
    while (now_ms() - t0 < ms)
        if (!r64(uc, UC_SIGNAL + 8))
            return 0;
    printf("the queue stopped: %llu packets written, %llu read\n", (unsigned long long)written,
           (unsigned long long)r64(uc, UC_QUEUE + AQ_READ_ID));
    for (int k = 0; k < NXCC; k++) {
        select_queue(k, QUEUE_SEL);
        printf("  XCC %d: rptr 0x%x wptr 0x%x HQD error 0x%x status 0x%x, page fault status 0x%x\n", k,
               rreg(gc0[k] + CP_HQD_PQ_RPTR), rreg(gc0[k] + CP_HQD_PQ_WPTR_LO), rreg(gc0[k] + CP_HQD_ERROR),
               rreg(gc0[k] + CP_HQD_HQ_STATUS0), rreg(gc0[k] + VM_L2_PROTECTION_FAULT_STATUS));
        select_queue(k, 0);
    }
    return -1;
}

// gfx_v9_4_3_soft_reset. The CPs keep state across a halt of the MECs, even from amdgpu. Without the reset
// the XCCs can lose step in the packets of the queue, at once or later, and then all of them wait.
static void cp_reset(int k) {
    uint64_t r = gc0[k] + GRBM_SOFT_RESET;
    for (int on = 1; on >= 0; on--) {
        wreg(r, on ? rreg(r) | SOFT_RESET_CP_CPF_CPC : rreg(r) & ~SOFT_RESET_CP_CPF_CPC);
        (void)rreg(r);
        usleep(50);
    }
}

// all MECs run before the first XCC gets its queue, as under KFD
static int queue_start(void) {
    for (int k = 0; k < NXCC; k++)
        mec_enable(k, 0);
    for (int k = 0; k < NXCC; k++)
        cp_reset(k);
    ring_build();
    written = 0;
    for (int k = 0; k < NXCC; k++)
        mqd_build(k);
    hdp_flush();
    for (int k = 0; k < NXCC; k++)
        mec_enable(k, 1);
    usleep(50000);
    for (int k = 0; k < NXCC; k++)
        hqd_load(k);
    usleep(5000);
    return queue_barrier(500) || queue_barrier(500);
}

// gfx_v9_4_3_xcc_kcq_fini_register and _kiq_fini_register. Every XCC gets its dequeue request before
// the first wait. Returns how many queues had to be cleared by hand.
static int queue_stop(void) {
    int forced = 0;
    for (int k = 0; k < NXCC; k++) {
        select_queue(k, QUEUE_SEL);
        if (rreg(gc0[k] + CP_HQD_ACTIVE) & 1)
            wreg(gc0[k] + CP_HQD_DEQUEUE_REQUEST, 1);
        select_queue(k, 0);
    }
    for (int k = 0; k < NXCC; k++) {
        uint64_t g = gc0[k];
        select_queue(k, QUEUE_SEL);
        if (wait_reg(g + CP_HQD_ACTIVE, 1, 0, 2000)) {
            printf("XCC %d: the queue did not stop\n", k);
            wreg(g + CP_HQD_ACTIVE, 0);
            forced++;
        }
        wreg(g + CP_HQD_DEQUEUE_REQUEST, 0);
        wreg(g + CP_HQD_IQ_TIMER, 0);
        wreg(g + CP_HQD_IB_CONTROL, 0);
        wreg(g + CP_HQD_PERSISTENT_STATE, PERSISTENT_STATE_DEFAULT);
        wreg(g + CP_HQD_PQ_DOORBELL_CONTROL, DOORBELL_EN);
        wreg(g + CP_HQD_PQ_DOORBELL_CONTROL, 0);
        wreg(g + CP_HQD_PQ_RPTR, 0);
        wreg(g + CP_HQD_PQ_WPTR_HI, 0);
        wreg(g + CP_HQD_PQ_WPTR_LO, 0);
        select_queue(k, 0);
    }
    return forced;
}

// dbgdev_wave_reset_wavefronts: ends the waves that a failed program left, so that the queue goes on
static void kill_waves(void) {
    for (int k = 0; k < NXCC; k++) {
        wreg(gc1[k] + GRBM_GFX_INDEX, GFX_INDEX_ALL);
        wreg(gc0[k] + SQ_CMD, SQ_CMD_KILL_ALL);
        wreg(gc1[k] + GRBM_GFX_INDEX, at_start(k, GC1, GRBM_GFX_INDEX));
    }
    usleep(100000);
}

// ---- the command ----

static void param_write(void) {
    const uint64_t v[15] = {
        BM_MAGIC, uc_mc, UC_OFF, UC_BYTES, DATA_VA, DATA_OFF, DATA_BYTES, uc_mc, uc_mc + UC_QUEUE,
        uc_mc + UC_SIGNAL, uc_mc + UC_FIRST, 4 * DOORBELL_INDEX, MMIO_REG_HOLE_OFFSET,
        nps == 1 ? 0 : PIECE, HALF_OFF,
    };
    for (uint32_t i = 0; i < 15; i++)
        w64(win, OFF_PARAM + 8 * i, v[i]);
    hdp_flush();
}

// in its own process group; its exit code, 124 when the time is up
static int run_command(char **argv, double seconds) {
    fflush(stdout);
    pid_t pid = fork();
    if (pid == 0) {
        setpgid(0, 0);
        for (int i = 0; i < 4; i++)
            dup2(bar_fd[i], BM_FD + i);
        execvp(argv[0], argv);
        fprintf(stderr, "%s: %s\n", argv[0], strerror(errno));
        _exit(127);
    }
    int st;
    for (double t0 = now_ms(); pid > 0; usleep(20000)) {
        if (waitpid(pid, &st, WNOHANG) == pid)
            return WIFEXITED(st) ? WEXITSTATUS(st) : 128 + WTERMSIG(st);
        if (now_ms() - t0 > seconds * 1e3) {
            kill(-pid, SIGKILL);
            waitpid(pid, &st, 0);
            return 124;
        }
    }
    return 125;
}

// Reads only. The state amdgpu's unload leaves; anything else means that a driver is loaded or that an
// earlier run did not clean up.
static int is_unloaded(const char *dev) {
    char path[512];
    snprintf(path, sizeof(path), "%s/driver", dev);
    if (!access(path, F_OK) || !rreg(mp0 + C2PMSG_81) || !(rreg(mp0 + C2PMSG_64) & PSP_READY) ||
        rreg(nbio + REMAP_HDP_MEM_FLUSH_CNTL) != MMIO_REG_HOLE_OFFSET)
        return 0;
    for (int k = 0; k < NXCC; k++)
        if ((rreg(gc0[k] + CP_MEC_CNTL) & MEC_HALT_BOTH) != MEC_HALT_BOTH ||
            (rreg(gc1[k] + RLC_CNTL) & RLC_ENABLE_F32) || rreg(gc1[k] + RLC_STAT) ||
            (rreg(gc1[k] + RLC_GPM_STAT) & GPM_STAT_RLC_BUSY) || (rreg(gc0[k] + VM_L2_CNTL) & 1))
            return 0;
    return 1;
}

// the window and the uncached heap must lie in every system aperture, the data heap outside it and
// outside the AGP aperture
static int layout_fits(void) {
    for (int k = 0; k < NXCC; k++) {
        uint64_t lo = (uint64_t)rreg(gc0[k] + MC_VM_SYSTEM_APERTURE_LOW_ADDR) << 18;
        uint64_t hi = ((uint64_t)rreg(gc0[k] + MC_VM_SYSTEM_APERTURE_HIGH_ADDR) << 18) + 0x3ffff;
        uint64_t bot = (uint64_t)(rreg(gc0[k] + MC_VM_AGP_BOT) & 0xffffff) << 24;
        uint64_t top = (uint64_t)(rreg(gc0[k] + MC_VM_AGP_TOP) & 0xffffff) << 24 | 0xffffff;
        if (win_mc < lo || uc_mc + UC_BYTES - 1 > hi || DATA_VA + DATA_BYTES > lo ||
            (bot < top && bot < DATA_VA + DATA_BYTES && top >= DATA_VA))
            return 0;
    }
    return 1;
}

static int stop_gpu(uint32_t status2[NXCC]) {
    int bad = queue_stop();
    for (int k = 0; k < NXCC; k++)
        mec_enable(k, 0);
    for (int k = 0; k < NXCC; k++)
        if (rreg(gc1[k] + RLC_CNTL) & RLC_ENABLE_F32)
            bad |= set_clock_gating(k, at_start(k, GC1, RLC_CGCG_CGLS_CTRL));
    bad |= smu_message(PPSMC_MSG_PREPARE_FOR_DRIVER_UNLOAD);
    for (int k = 0; k < NXCC; k++)
        bad |= rlc_stop(k);
    bad |= psp_stop();
    bad |= undo_restore();
    for (uint32_t o = 0; o < OFF_FW; o += 4)
        w32(win, o, 0);
    for (uint32_t o = 0; o < DATA_BYTES / GIB * 8; o += 4)
        w32(win, OFF_PT + o, 0);
    hdp_flush();
    for (int k = 0; k < NXCC; k++)
        if (rreg(gc1[k] + RLC_STAT) || (rreg(gc1[k] + RLC_GPM_STAT) & GPM_STAT_RLC_BUSY) ||
            rreg(gc0[k] + GRBM_STATUS2) != status2[k]) {
            printf("XCC %d is not idle: GRBM_STATUS2 0x%08x\n", k, rreg(gc0[k] + GRBM_STATUS2));
            bad = 1;
        }
    return bad;
}

int main(int argc, char **argv) {
    setvbuf(stdout, NULL, _IOLBF, 0);
    if (argc == 4 && !strcmp(argv[1], "save"))
        return setup(argv[2], 0) || state_save(argv[3]);
    if (argc < 7 || strcmp(argv[1], "run") || atof(argv[5]) <= 0) {
        fprintf(stderr, "usage: %s save DEV STATE\n       %s run DEV STATE FWDIR SECONDS CMD [ARG...]\n", argv[0],
                argv[0]);
        return 2;
    }
    if (setup(argv[2], 1) || load_firmware(argv[4]))
        return 1;
    if (state_load(argv[3])) {
        printf("%s is not a complete state of a loaded amdgpu\n", argv[3]);
        return 1;
    }
    win = map_bar(0, WIN_OFF, WIN_BYTES, PROT_READ | PROT_WRITE);
    uc = map_bar(1, UC_OFF, UC_FIRST, PROT_READ | PROT_WRITE);
    doorbells = map_bar(2, 0, 4096, PROT_READ | PROT_WRITE);
    win_mc = vram_mc + WIN_OFF;
    uc_mc = vram_mc + UC_OFF;
    if (!is_unloaded(argv[2]) || !layout_fits()) {
        printf("the GPU is not as amdgpu's unload leaves it: nothing was sent to it\n");
        return 3;
    }
    undo_take();
    for (int k = 0; k < NXCC; k++)
        if (at_start(k, HQD, CP_HQD_ACTIVE) & 1) {
            printf("XCC %d still has a queue: nothing was sent to it\n", k);
            return 3;
        }
    if (stage_firmware()) {
        printf("VRAM does not read back\n");
        return 1;
    }

    uint32_t status2[NXCC];
    for (int k = 0; k < NXCC; k++)
        status2[k] = rreg(gc0[k] + GRBM_STATUS2);
    int bad = psp_start(), rc = 0;
    if (!bad) {
        page_table_build();
        for (int k = 0; k < NXCC; k++)
            bad |= gfxhub_start(k);
        for (int k = 0; k < NXCC; k++)
            rlc_start(k);
        wreg(nbio + RCC_DOORBELL_APER_EN, doorbell_aper);
    }
    if (!bad)
        bad = queue_start();
    if (!bad) {
        printf("GPU started\n");
        param_write();
        rc = run_command(argv + 6, atof(argv[5]));
        printf("%s: exit %d\n", argv[6], rc);
        if (rc)
            kill_waves();
        written = r64(uc, UC_QUEUE + AQ_WRITE_ID);
        rc |= queue_barrier(3000);
    }
    if (stop_gpu(status2)) {
        printf("the GPU did not return to its state at the start: reboot before loading a driver\n");
        return 6;
    }
    printf("GPU stopped\n");
    return bad ? 4 : rc ? 5 : 0;
}
