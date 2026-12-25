#!/bin/bash
# Launched by launchdchrootexec (which has already set DYLD_INSERT_LIBRARIES to
# libmachook.dylib). Prepend our identitysvc interpose there, then exec so the
# process keeps the launchd job PID and can check in its MachServices.
export DYLD_INSERT_LIBRARIES="/private/tmp/libod_identitysvc_shim.dylib:$DYLD_INSERT_LIBRARIES"
export OS_ACTIVITY_DT_MODE=YES
export OS_ACTIVITY_MODE=debug
exec /usr/libexec/opendirectoryd "$@"
