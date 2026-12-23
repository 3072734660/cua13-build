#include <os/log.h>
#include <stdio.h>

int main(void) {
    os_log_t log = os_log_create("com.apple.opendirectoryd", "nodeconfig");
    printf("log=%p error=%d default=%d info=%d debug=%d fault=%d\n",
           (void *)log,
           os_log_type_enabled(log, OS_LOG_TYPE_ERROR),
           os_log_type_enabled(log, OS_LOG_TYPE_DEFAULT),
           os_log_type_enabled(log, OS_LOG_TYPE_INFO),
           os_log_type_enabled(log, OS_LOG_TYPE_DEBUG),
           os_log_type_enabled(log, OS_LOG_TYPE_FAULT));
    os_log_error(log, "round44 os_log test");
    return 0;
}
