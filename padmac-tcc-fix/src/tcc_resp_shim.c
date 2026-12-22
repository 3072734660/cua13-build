// Inject into com.apple.tccd.system: when macOS's responsibility subsystem
// cannot resolve a responsible audit token on padmac, treat the caller's own
// audit token as its responsible token (the semantic effect the platform's
// responsibility system would give for an ordinary standalone app).
//
// signature from the macOS libquarantine responsibility SPI:
//   int responsibility_get_responsible_audit_token_for_audit_token(
//       const void *token, void *out, uint64_t *x, void *y);
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <stdint.h>
#include <libproc.h>

extern int responsibility_get_responsible_audit_token_for_audit_token(
    const void *token, void *out, void *x, void *y);
extern void *responsibility_get_attribution_for_audittoken(const void *token, int x);
extern const void *responsibility_identity_get_binary_entitlement_data(void *identity, uint64_t *length);
extern const char *responsibility_identity_get_binary_path(void *identity);
extern const char *responsibility_identity_get_binary_signing_id(void *identity);
extern uint64_t responsibility_identity_get_csflags(void *identity);
extern uint32_t responsibility_identity_get_platform(void *identity);
extern uint32_t responsibility_identity_get_sdk(void *identity);
extern void responsibility_identity_release(void *identity);
extern int responsibility_get_pid_responsible_for_pid(int pid);
extern int responsibility_set_pid_responsible_for_pid(int pid, int responsible);

__attribute__((constructor))
static void MacWSRespShimLoaded(void) {
    fprintf(stderr, "[tcc_resp_shim] loaded in pid %d\n", getpid());
}

// Audit token layout: val[5] is the pid. Only fabricate a responsibility for
// the DSH CUA helper; other clients must retain the platform's previous
// (failing) responsibility path, not inherit the helper's TCC grants.
static int MacWSIsCUAHelperToken(const void *token) {
    if (!token) return 0;
    uint32_t pid = ((const uint32_t *)token)[5];
    if (!pid) return 0;
    char path[4096];
    int n = proc_pidpath((int)pid, path, sizeof(path));
    if (n <= 0) return 0;
    return strstr(path, "DSH Computer Use.app") != NULL &&
           strstr(path, "/dsh-cua-native") != NULL;
}

static int MacWSResponsibleSelf(const void *token, void *out, void *x, void *y) {
    (void)x; (void)y;
    if (token && out && MacWSIsCUAHelperToken(token)) {
        memcpy(out, token, 32);  // audit_token_t is 8 * uint32_t
        fprintf(stderr, "[tcc_resp_shim] resolved self audit token: in=%p out=%p\n", token, out);
        return 0;
    }
    fprintf(stderr, "[tcc_resp_shim] null token/out: in=%p out=%p\n", token, out);
    return 22;  // EINVAL
}

#define DYLD_INTERPOSE(_replacement, _replacee) \
    __attribute__((used)) static struct { const void *replacement; const void *replacee; } \
    _interpose_##_replacee __attribute__((section("__DATA,__interpose"))) = \
        { (const void *)(unsigned long)&_replacement, (const void *)(unsigned long)&_replacee };

DYLD_INTERPOSE(MacWSResponsibleSelf, responsibility_get_responsible_audit_token_for_audit_token)

static char MacWSIdentityStorage[16];
static const char MacWSHelperPath[] =
    "/private/tmp/cua13/DSH Computer Use.app/Contents/MacOS/dsh-cua-native";

static void *MacWSGetAttributionForAuditToken(const void *token, int x) {
    if (!MacWSIsCUAHelperToken(token)) {
        fprintf(stderr, "[tcc_resp_shim] non-helper get_attribution denied token=%p\n", token);
        return NULL;
    }
    fprintf(stderr, "[tcc_resp_shim] get_attribution token=%p x=%d -> fake identity\n", token, x);
    return MacWSIdentityStorage;
}
static const void *MacWSIdentityEntitlementData(void *identity, uint64_t *length) {
    if (length) *length = 0;
    return NULL;
}
static const char *MacWSIdentityBinaryPath(void *identity) {
    return MacWSHelperPath;
}
static const char *MacWSIdentitySigningID(void *identity) {
    return "dsh-cua-native";
}
static uint64_t MacWSIdentityCSFlags(void *identity) { return 0; }
static uint32_t MacWSIdentityPlatform(void *identity) { return 0; }
static uint32_t MacWSIdentitySDK(void *identity) { return 0; }
static void MacWSIdentityRelease(void *identity) {}
static int MacWSResponsiblePid(int pid) { return pid; }
static int MacWSSeedPidResponsible(int pid, int responsible) { return 0; }

DYLD_INTERPOSE(MacWSGetAttributionForAuditToken, responsibility_get_attribution_for_audittoken)
DYLD_INTERPOSE(MacWSIdentityEntitlementData, responsibility_identity_get_binary_entitlement_data)
DYLD_INTERPOSE(MacWSIdentityBinaryPath, responsibility_identity_get_binary_path)
DYLD_INTERPOSE(MacWSIdentitySigningID, responsibility_identity_get_binary_signing_id)
DYLD_INTERPOSE(MacWSIdentityCSFlags, responsibility_identity_get_csflags)
DYLD_INTERPOSE(MacWSIdentityPlatform, responsibility_identity_get_platform)
DYLD_INTERPOSE(MacWSIdentitySDK, responsibility_identity_get_sdk)
DYLD_INTERPOSE(MacWSIdentityRelease, responsibility_identity_release)
DYLD_INTERPOSE(MacWSResponsiblePid, responsibility_get_pid_responsible_for_pid)
DYLD_INTERPOSE(MacWSSeedPidResponsible, responsibility_set_pid_responsible_for_pid)
