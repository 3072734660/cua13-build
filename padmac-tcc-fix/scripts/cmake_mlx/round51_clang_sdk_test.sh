echo "=== round51 clang with SDKROOT test (no binary dumps) ==="
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
ls -l /usr/bin/cc /usr/bin/clang /usr/local/bin/clang /usr/local/bin/clang++ /usr/local/bin/ninja 2>&1
echo --- straightforward clang with SDKROOT ---
cd /private/tmp/round51_cmake_smoke
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk /usr/local/bin/clang main.c -o smoke_local 2>&1 | head -12
echo compile_rc=${PIPESTATUS[0]}
ls -l smoke_local 2>&1
./smoke_local 2>&1 | head -2
echo --- llvm18 with SDKROOT ---
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk /usr/local/opt/llvm-18.1.8/bin/clang main.c -o smoke_llvm18 2>&1 | head -12
echo llvm_compile_rc=${PIPESTATUS[0]}
./smoke_llvm18 2>&1 | head -2
' 2>&1
echo host_rc=$?
echo '=== done ==='
