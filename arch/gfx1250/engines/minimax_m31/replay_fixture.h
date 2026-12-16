// Shared by the two standalone replay tests. No model loader is linked.
#include <stddef.h>
#include <stdint.h>

enum { RANKS = 4, LAYERS = 60, RING = 4096, ROWS = 8, SLOT = 4096 };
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

extern unsigned forward_one_token(uintptr_t, unsigned);
