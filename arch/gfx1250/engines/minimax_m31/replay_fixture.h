// Shared by the two standalone replay tests. No model loader is linked.
#include <stddef.h>
#include <stdint.h>

enum { RANKS = 4, LAYERS = 60, RING = 4096, ROWS = 8, SLOT = 4096 };
#ifndef MM_CHUNK_GQA
#define MM_CHUNK_GQA 0
#endif
#ifndef MM_GROUPED_MOE
#define MM_GROUPED_MOE 0
#endif
enum {
    QK = 6, GQA = 7, ROUTER = 9, GATE_UP = 13, DOWN = 14, REDUCE = 15, MERGE = 16,
    SCORE = 17, TOPK = 18, GROUP = 19, FOLD = 20, KERNELS = 19 + 2 * MM_GROUPED_MOE
};

typedef struct {
    uint16_t header, setup, block, by, bz, reserved;
    uint32_t grid, gy, gz, private_bytes, lds;
    uintptr_t code;
    uint32_t *args;
    uint64_t reserved2, completion;
} Packet;
_Static_assert(sizeof(Packet) == 64 && offsetof(Packet, code) == 32, "AQL packet layout");

extern uint64_t layers[RANKS][LAYERS][40];

static void fail(const char *message, size_t length) {
    __asm__ volatile("syscall"
                     :
                     : "a"(1), "D"(2), "S"(message), "d"(length)
                     : "rcx", "r11", "memory");
    __asm__ volatile("syscall" : : "a"(231), "D"(1) : "rcx", "r11", "memory");
    __builtin_unreachable();
}
#define CHECK(x)                                                                                   \
    do {                                                                                           \
        if (!(x))                                                                                  \
            fail("Failed " #x "\n", sizeof("Failed " #x "\n") - 1);                                \
    } while (0)

static inline uintptr_t address(const uint32_t *args, unsigned byte) {
    return args[byte / 4] | ((uintptr_t)args[byte / 4 + 1] << 32);
}

// In pipelined mode the two attention packets point at the second
// 128-byte record. The grid bounds the number of RowMeta records read.
static inline void check_gqa_args(const uint32_t *a, const uint32_t *index, unsigned rows) {
    CHECK(index && a == index + (MM_CHUNK_GQA ? 32 : 0));
    if (!MM_CHUNK_GQA)
        return;
    for (unsigned byte = 0; byte < 32; byte += 8)
        CHECK(address(a, byte) == address(index, byte));
    CHECK(address(a, 32) == address(index, 48));
    CHECK(address(a, 40) == address(index, 56));
    CHECK(address(a, 56) == 0 && address(a, 64) == address(index, 88));
    CHECK(a[18] == ROWS && a[19] == 16 && a[20] == 1 && a[21] == index[11]);
    CHECK(a[22] == 6144 * 2 && a[23] == 0);
    const uint32_t *meta = (const uint32_t *)address(a, 48);
    CHECK(meta);
    for (unsigned r = 0; r < rows; ++r, meta += 4) {
        CHECK(meta[0] == index[8] + r && meta[1] == 0);
        CHECK(meta[2] == meta[0] / 128 && meta[3] == a[21]);
    }
}

extern unsigned forward_one_token(uintptr_t, unsigned);
