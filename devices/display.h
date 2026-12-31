#pragma once
#include <stdint.h>

// Scalar operations from mncs.platform.linux_device.v1::device.
enum { RECTANGLE=2, LAYER=3, RESIZE=4, HIT_TEST=7, FRAME=9, SDL_EVENT=12 };
enum { POINTER_HIT=256, REPAINT=257, CHECK_EXTENT=258 };
uint64_t display_call(const uint64_t args[9]);
#define display(...) display_call((const uint64_t[9]){__VA_ARGS__})
