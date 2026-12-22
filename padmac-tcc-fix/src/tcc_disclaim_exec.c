// Launch a target with macOS "responsible process" responsibility disclaimed.
// based on the documented responsibility_spawnattrs_setdisclaim + POSIX_SPAWN_SETEXEC
// pattern (orca tcc-disclaim-macos). Tested against padmac 13.4.
#include <spawn.h>
#include <dlfcn.h>
#include <unistd.h>
#include <stdio.h>
#include <string.h>
#include <errno.h>

extern char **environ;

typedef int (*setdisclaim_fn)(posix_spawnattr_t *, int);

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: %s <command> [args...]\n", argv[0]);
        return 2;
    }
    setdisclaim_fn set_disclaim =
        (setdisclaim_fn)dlsym(RTLD_DEFAULT, "responsibility_spawnattrs_setdisclaim");
    fprintf(stderr, "[tcc_disclaim_exec] setdisclaim=%p\n", (void *)set_disclaim);
    if (set_disclaim != NULL) {
        posix_spawnattr_t attr;
        if (posix_spawnattr_init(&attr) == 0) {
            posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETEXEC);
            int rc = set_disclaim(&attr, 1);
            fprintf(stderr, "[tcc_disclaim_exec] setdisclaim_rc=%d\n", rc);
            int err = posix_spawn(NULL, argv[1], NULL, &attr, &argv[1], environ);
            fprintf(stderr, "[tcc_disclaim_exec] posix_spawn_err=%d (%s)\n", err, strerror(err));
            posix_spawnattr_destroy(&attr);
        }
    }
    execvp(argv[1], &argv[1]);
    fprintf(stderr, "[tcc_disclaim_exec] exec %s failed: %s\n", argv[1], strerror(errno));
    return 127;
}
