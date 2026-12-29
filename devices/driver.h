// Single-threaded bounded output for the compiler's JSON driver.
#define printf(...) do { int nc=snprintf(out+used,capacity-used,__VA_ARGS__); if(nc<0 || (size_t)nc>=capacity-used) mncs_trap("output capacity"); used+=(size_t)nc; } while(0)
#define fputs(text,stream) printf("%s",text)
