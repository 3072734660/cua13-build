#!/bin/sh
# padmac compatibility wrapper: the stock /usr/bin/cc shim cannot load
# libxcrun on this arm64e/iPadOS runtime.  Use the working CLT clang and
# provide its SDKROOT default so header lookup works from CMake/Ninja/make.
export SDKROOT="${SDKROOT:-/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk}"
exec /usr/local/bin/clang "$@"
