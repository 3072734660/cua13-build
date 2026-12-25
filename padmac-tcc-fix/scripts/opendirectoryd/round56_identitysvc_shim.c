#include <errno.h>
#include <unistd.h>

extern int __identitysvc(int opcode, void *arg);

static int padmac_identitysvc(int opcode, void *arg) {
    (void)opcode;
    (void)arg;
    /* iPadOS has no macOS kauth identity syscall.  Returning an error makes
     * SystemCache retry in a tight loop and flood stderr.  Keep this helper
     * thread parked instead; it is an async kernel-identity worker, not the
     * main OpenDirectory startup path. */
    for (;;) sleep(3600);
    return -1;
}

__attribute__((used)) static struct {
    const void *replacement;
    const void *replacee;
} interpose_identitysvc __attribute__((section("__DATA,__interpose"))) = {
    (const void *)&padmac_identitysvc,
    (const void *)&__identitysvc
};

__attribute__((constructor)) static void padmac_shim_ctor(void) {
    const char msg[] = "[padmac-shim] loaded\n";
    write(2, msg, sizeof(msg) - 1);
}
