#include <Security/Security.h>
#include <CoreFoundation/CoreFoundation.h>
#include <string.h>
#include <stdio.h>

static void show(const char *tag, OSStatus st) { printf("%s status=%d (0x%08x)\n", tag, (int)st, (unsigned)st); }

int main(void) {
    const char *path = "/Users/root/Library/Keychains/login.keychain-db";
    SecKeychainRef kc = NULL;
    OSStatus st = SecKeychainOpen(path, &kc);
    show("open", st); printf("kc=%p\n", (void *)kc);
    if (!kc) return 2;
    SecKeychainStatus ks = 0;
    st = SecKeychainGetStatus(kc, &ks); show("getstatus", st); printf("keychain_status=0x%x\n", (unsigned)ks);
    SecKeychainSettings settings = { SEC_KEYCHAIN_SETTINGS_VERS1, false, false, 0 };
    st = SecKeychainCopySettings(kc, &settings); show("copysettings", st);
    printf("settings version=%u lockOnSleep=%d useLockInterval=%d lockInterval=%u\n",
           (unsigned)settings.version, settings.lockOnSleep, settings.useLockInterval, (unsigned)settings.lockInterval);
    st = SecKeychainUnlock(kc, 0, NULL, false); show("unlock_nopass", st);
    const char *svc = "cua13.r53.api"; const char *acct = "cua13-r53"; const char *pw = "r53-temp-password";
    SecKeychainItemRef item = NULL;
    st = SecKeychainAddGenericPassword(kc, (UInt32)strlen(svc), svc, (UInt32)strlen(acct), acct, (UInt32)strlen(pw), pw, &item);
    show("add", st); printf("item=%p\n", (void *)item);
    if (item) CFRelease(item);
    UInt32 outlen = 0; void *out = NULL; SecKeychainItemRef found = NULL;
    st = SecKeychainFindGenericPassword(kc, (UInt32)strlen(svc), svc, (UInt32)strlen(acct), acct, &outlen, &out, &found);
    show("find", st); printf("find_len=%u found=%p\n", (unsigned)outlen, (void *)found);
    if (out) { printf("find_data=%.*s\n", (int)outlen, (char*)out); SecKeychainItemFreeContent(NULL, out); }
    if (found) {
        st = SecKeychainItemDelete(found); show("delete", st); CFRelease(found);
    }
    CFRelease(kc);
    return 0;
}
