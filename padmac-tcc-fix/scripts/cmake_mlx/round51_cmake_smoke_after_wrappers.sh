echo "=== round51 install cc/c++ wrappers, then actually configure/build CMake project ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'set -e; install -m 755 /private/tmp/round51_cc_wrapper.sh /usr/local/bin/cc; install -m 755 /private/tmp/round51_cxx_wrapper.sh /usr/local/bin/c++; echo wrappers_installed; which cc c++' 2>&1
echo wrapper_rc=$?
timeout 120 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
set -x
cd /private/tmp/round51_cmake_smoke
rm -rf build
cmake -S . -B build -G Ninja 2>&1
echo configure_rc=$?
if [ -f build/build.ninja ]; then cmake --build build 2>&1; echo build_rc=$?; ./build/smoke 2>&1; echo smoke_rc=$?; ctest --test-dir build 2>&1 | tail -5; fi
' 2>&1
echo host_rc=$?
echo '=== done ==='
