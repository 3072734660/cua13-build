#import <Foundation/Foundation.h>
#import <ApplicationServices/ApplicationServices.h>
#include <stdio.h>
#include <stdlib.h>
#include <dlfcn.h>

typedef int (*resp_pid_fn)(int);
extern int responsibility_get_pid_responsible_for_pid(int);
extern int responsibility_set_caller_responsible_for_self(void);
extern int responsibility_set_pid_responsible_for_pid(int, int);

__attribute__((constructor))
static void MacWSAXPromptOnLoad(void) {
    if (!getenv("MACWS_AX_PROMPT")) return;
    int setself = responsibility_set_caller_responsible_for_self();
    int setpid = responsibility_set_pid_responsible_for_pid(getpid(), getpid());
    int resp_before = responsibility_get_pid_responsible_for_pid(getpid());
    CFStringRef keys[] = { kAXTrustedCheckOptionPrompt };
    CFTypeRef values[] = { kCFBooleanTrue };
    CFDictionaryRef options = CFDictionaryCreate(
        NULL, (const void **)keys, (const void **)values, 1,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    Boolean trusted = AXIsProcessTrustedWithOptions(options);
    resp_pid_fn rp = (resp_pid_fn)dlsym(RTLD_DEFAULT, "responsibility_get_pid_responsible_for_pid");
    const char *dl_error = rp ? "" : (dlerror() ? "yes" : "no");
    int responsible = responsibility_get_pid_responsible_for_pid(getpid());
    fprintf(stderr, "[macws_ax_prompt] pid=%d trusted=%d responsible=%d before=%d setself=%d setpid=%d dlsym=%p dlerror=%s\n",
            getpid(), trusted, responsible, resp_before, setself, setpid, (void *)rp, dl_error);
    if (options) CFRelease(options);
}
