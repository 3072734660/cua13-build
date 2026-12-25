#!/bin/bash
# launchdchrootexec has already injected libmachook.dylib and set
# DYLD_INSERT_LIBRARIES. Add the identitysvc interpose there and keep the PID
# (exec) so launchd associates opendirectoryd's MachServices with this job.
export DYLD_INSERT_LIBRARIES="/opt/local/libexec/macws-od/libod_identitysvc_shim.dylib:$DYLD_INSERT_LIBRARIES"
exec /usr/libexec/opendirectoryd "$@"
