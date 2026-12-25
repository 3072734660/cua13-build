#include <stdio.h>
#include <mach/mach.h>
#include <servers/bootstrap.h>

static void test(const char *name) {
    mach_port_t bp = MACH_PORT_NULL;
    kern_return_t kr = task_get_bootstrap_port(mach_task_self(), &bp);
    if (kr != KERN_SUCCESS) { printf("%s: task_get_bootstrap_port kr=%d\n", name, kr); return; }
    mach_port_t port = MACH_PORT_NULL;
    kr = bootstrap_look_up(bp, name, &port);
    printf("%s: lookup kr=%d port=%u\n", name, kr, (unsigned)port);
    if (kr == 0 && port != MACH_PORT_NULL) mach_port_deallocate(mach_task_self(), port);
}
int main(void) {
    test("com.apple.system.opendirectoryd.libinfo");
    test("com.apple.diskmanagementd");
    test("com.apple.audio.AudioComponentRegistrar");
    test("com.apple.system.opendirectoryd.membership");
    test("com.apple.metadata.mds.xpcs");
    return 0;
}
