#include <Security/Security.h>
#include <CoreFoundation/CoreFoundation.h>
#include <stdio.h>
int main(void) {
    const char *s = "anchor apple";
    CFStringRef cs = CFStringCreateWithCString(NULL, s, kCFStringEncodingUTF8);
    SecRequirementRef req = NULL;
    CFErrorRef err = NULL;
    OSStatus st = SecRequirementCreateWithStringAndErrors(cs, kSecCSDefaultFlags, &err, &req);
    printf("CFString len=%ld create_status=%d req=%p err=%p\n", (long)CFStringGetLength(cs), (int)st, (void*)req, (void*)err);
    if (err) { CFStringRef d = CFErrorCopyDescription(err); char buf[512]; if (d && CFStringGetCString(d, buf, sizeof buf, kCFStringEncodingUTF8)) printf("desc=%s\n", buf); else printf("no description\n"); }
    return st == 0 ? 0 : 2;
}
