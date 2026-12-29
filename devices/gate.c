#include "descriptor.c"
uint64_t mncs_terminal_authorize(uint64_t bound,uint64_t requested,uint64_t device,
        uint64_t current,uint64_t rights,uint64_t operation,uint64_t generation,
        uint64_t live,uint64_t remaining,uint64_t bytes) {
    return mncs_entry(bound,requested,device,current,rights,operation,generation,live,remaining,bytes);
}
