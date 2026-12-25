#!/bin/sh
# padmac compatibility wrapper for the same reason as /usr/local/bin/cc.
export SDKROOT="${SDKROOT:-/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk}"
exec /usr/local/bin/clang++ "$@"
