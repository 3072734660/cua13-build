#include <stdio.h>
#include <stdint.h>
extern void *_dyld_get_image_header(unsigned);
int main(void) {
    uint32_t *h = (uint32_t *)_dyld_get_image_header(0);
    printf("self magic=%08x cputype=%08x cpusubtype=%08x\n", h[0], h[1], h[2]);
    return 0;
}
