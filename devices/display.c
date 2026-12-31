// Isolate the generated Platform translation unit from the raster entry.
#include "platform.c"
#include "display.h"

uint64_t display_call(const uint64_t args[9]) {
    return mncs_entry(args[0],args[1],args[2],args[3],args[4],args[5],args[6],args[7],args[8]);
}
