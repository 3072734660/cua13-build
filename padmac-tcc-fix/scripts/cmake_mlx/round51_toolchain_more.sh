echo "=== round51 toolchain lookup and SDKROOT behavior ==="
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo PATH=$PATH
for x in cc c++ gcc g++ clang clang++ xcrun ld; do printf "%s: " "$x"; which -a "$x" 2>/dev/null | tr "\n" " "; echo; done
ls -l /usr/local/bin/cc /usr/local/bin/c++ /usr/local/bin/xcrun 2>&1 | sed "s/^/  /"
echo --- /usr/bin/cc with SDKROOT compile ---
cd /private/tmp/round51_cmake_smoke
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk /usr/bin/cc main.c -o smoke_cc_sdk 2>&1 | head -6
echo cc_sdk_rc=${PIPESTATUS[0]}
ls -l smoke_cc_sdk 2>&1 | sed "s/^/  /"
./smoke_cc_sdk 2>&1 | head -2
echo --- run_bash SDKROOT default ---
echo SDKROOT=${SDKROOT-UNSET} CC=${CC-UNSET} CXX=${CXX-UNSET}
echo --- run_bash.sh relevant lines ---
grep -nE "PATH=|SDKROOT|export" /var/jb/usr/macOS/bin/run_bash.sh | head -40
' 2>&1
echo host_rc=$?
echo '=== done ==='
