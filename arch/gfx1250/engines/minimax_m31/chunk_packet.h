#pragma once
#include <stddef.h>
#include <stdint.h>

typedef struct {
    uint16_t header, setup, block, by, bz, reserved;
    uint32_t grid, gy, gz, private_bytes, lds;
    uintptr_t code;
    uint32_t *args;
    uint64_t reserved2, completion;
} Packet;
_Static_assert(sizeof(Packet) == 64 && offsetof(Packet, code) == 32, "AQL packet layout");
