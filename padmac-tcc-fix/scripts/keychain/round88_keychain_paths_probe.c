#include <Security/Security.h>
#include <Security/Authorization.h>
#include <CoreFoundation/CoreFoundation.h>
#include <string.h>
#include <stdio.h>

static void show(const char *tag, OSStatus st) {
    CFStringRef msg = SecCopyErrorMessageString(st, NULL);
    char buf[512] = "";
    if (msg) {
        CFStringGetCString(msg, buf, sizeof(buf), kCFStringEncodingUTF8);
        CFRelease(msg);
    }
    printf("%s status=%d (0x%08x) msg=%s\n", tag, (int)st, (unsigned)st, buf);
    fflush(stdout);
}

static void set_str(CFMutableDictionaryRef d, CFStringRef k, const char *s) {
    CFStringRef v = CFStringCreateWithCString(kCFAllocatorDefault, s, kCFStringEncodingUTF8);
    CFDictionarySetValue(d, k, v);
    CFRelease(v);
}

static const char *result_type(CFTypeRef x) {
    if (!x) return "NULL";
    CFTypeID t = CFGetTypeID(x);
    if (t == CFDataGetTypeID()) return "CFData";
    if (t == CFStringGetTypeID()) return "CFString";
    if (t == CFDictionaryGetTypeID()) return "CFDictionary";
    if (t == CFArrayGetTypeID()) return "CFArray";
    if (t == CFNumberGetTypeID()) return "CFNumber";
    if (t == CFBooleanGetTypeID()) return "CFBoolean";
    return "other";
}

static OSStatus do_item(CFStringRef service, CFStringRef account, int modern, const char *tag) {
    printf("--- %s modern=%d ---\n", tag, modern);
    CFMutableDictionaryRef a = CFDictionaryCreateMutable(kCFAllocatorDefault, 0,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFDictionarySetValue(a, kSecClass, kSecClassGenericPassword);
    CFDictionarySetValue(a, kSecAttrService, service);
    CFDictionarySetValue(a, kSecAttrAccount, account);
    const char *pw = "r88-temporary-password";
    CFDataRef data = CFDataCreate(kCFAllocatorDefault, (const UInt8 *)pw, (CFIndex)strlen(pw));
    CFDictionarySetValue(a, kSecValueData, data);
    CFRelease(data);
    if (modern) {
        // kSecUseDataProtectionKeychain is the public macOS 10.15+ switch.
        CFDictionarySetValue(a, kSecUseDataProtectionKeychain, kCFBooleanTrue);
    }
    CFTypeRef result = NULL;
    OSStatus st = SecItemAdd(a, &result);
    show("SecItemAdd", st);
    printf("add_result_type=%s ptr=%p\n", result_type(result), (const void *)result);
    if (result) { CFRelease(result); result = NULL; }
    CFRelease(a);

    CFMutableDictionaryRef q = CFDictionaryCreateMutable(kCFAllocatorDefault, 0,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFDictionarySetValue(q, kSecClass, kSecClassGenericPassword);
    CFDictionarySetValue(q, kSecAttrService, service);
    CFDictionarySetValue(q, kSecAttrAccount, account);
    CFDictionarySetValue(q, kSecReturnData, kCFBooleanTrue);
    if (modern) CFDictionarySetValue(q, kSecUseDataProtectionKeychain, kCFBooleanTrue);
    st = SecItemCopyMatching(q, &result);
    show("SecItemCopyMatching", st);
    printf("copy_result_type=%s ptr=%p\n", result_type(result), (const void *)result);
    if (result) { CFRelease(result); result = NULL; }
    CFRelease(q);

    CFMutableDictionaryRef d = CFDictionaryCreateMutable(kCFAllocatorDefault, 0,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFDictionarySetValue(d, kSecClass, kSecClassGenericPassword);
    CFDictionarySetValue(d, kSecAttrService, service);
    CFDictionarySetValue(d, kSecAttrAccount, account);
    if (modern) CFDictionarySetValue(d, kSecUseDataProtectionKeychain, kCFBooleanTrue);
    st = SecItemDelete(d);
    show("SecItemDelete(cleanup)", st);
    CFRelease(d);
    return st;
}

int main(void) {
    printf("round88 keychain paths diagnostic\n"); fflush(stdout);

    AuthorizationRef auth = NULL;
    OSStatus st = AuthorizationCreate(NULL, NULL, kAuthorizationFlagDefaults, &auth);
    show("AuthorizationCreate(default)", st);
    printf("auth=%p\n", (void *)auth); fflush(stdout);
    if (auth) { AuthorizationFree(auth, kAuthorizationFlagDefaults); auth = NULL; }

    st = AuthorizationCreate(NULL, NULL,
        kAuthorizationFlagInteractionAllowed | kAuthorizationFlagExtendRights | kAuthorizationFlagPreAuthorize,
        &auth);
    show("AuthorizationCreate(interactive/extend/preauth)", st);
    printf("auth2=%p\n", (void *)auth); fflush(stdout);
    if (auth) { AuthorizationFree(auth, kAuthorizationFlagDefaults); auth = NULL; }

    SecKeychainRef def = NULL;
    st = SecKeychainCopyDefault(&def);
    show("SecKeychainCopyDefault", st);
    printf("default_kc=%p\n", (void *)def); fflush(stdout);
    if (def) CFRelease(def);

    SecKeychainRef kc = NULL;
    const char *path = "/Users/root/Library/Keychains/login.keychain-db";
    st = SecKeychainOpen(path, &kc);
    show("SecKeychainOpen(explicit)", st);
    printf("explicit_kc=%p\n", (void *)kc); fflush(stdout);
    if (kc) {
        SecKeychainStatus ks = 0;
        st = SecKeychainGetStatus(kc, &ks);
        show("SecKeychainGetStatus(explicit)", st);
        printf("explicit_keychain_status=0x%x\n", (unsigned)ks);
        const char *svc = "cua13.r88.legacyprobe";
        const char *acct = "cua13-r88";
        const char *pw = "r88-temporary-password";
        SecKeychainItemRef item = NULL;
        st = SecKeychainAddGenericPassword(kc, (UInt32)strlen(svc), svc,
            (UInt32)strlen(acct), acct, (UInt32)strlen(pw), pw, &item);
        show("SecKeychainAddGenericPassword(explicit)", st);
        printf("legacy_item_after_add=%p\n", (void *)item);
        if (item) {
            st = SecKeychainItemDelete(item);
            show("SecKeychainItemDelete(cleanup)", st);
            CFRelease(item);
        }
        CFRelease(kc);
    }

    CFStringRef s1 = CFStringCreateWithCString(kCFAllocatorDefault, "cua13.r88.legacy", kCFStringEncodingUTF8);
    CFStringRef a1 = CFStringCreateWithCString(kCFAllocatorDefault, "cua13-r88", kCFStringEncodingUTF8);
    do_item(s1, a1, 0, "legacy SecItem");
    CFRelease(s1); CFRelease(a1);

    CFStringRef s2 = CFStringCreateWithCString(kCFAllocatorDefault, "cua13.r88.modern", kCFStringEncodingUTF8);
    CFStringRef a2 = CFStringCreateWithCString(kCFAllocatorDefault, "cua13-r88", kCFStringEncodingUTF8);
    do_item(s2, a2, 1, "data-protection SecItem");
    CFRelease(s2); CFRelease(a2);

    printf("=== diagnostic done ===\n");
    return 0;
}
