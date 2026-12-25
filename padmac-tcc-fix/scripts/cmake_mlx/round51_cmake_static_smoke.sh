echo "=== round51 CMake static library build smoke ==="
timeout 120 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
set -e
D=/private/tmp/round51_cmake_static_smoke
rm -rf "$D"; mkdir -p "$D"
cp /private/tmp/round51_cmake_static_CMakeLists.txt "$D/CMakeLists.txt"
cp /private/tmp/round51_cmake_static_lib.c "$D/lib.c"
cp /private/tmp/round51_cmake_static_main.c "$D/main.c"
cd "$D"
cmake -S . -B build -G Ninja 2>&1 | tail -12
cmake --build build 2>&1
./build/smoke
echo smoke_rc=$?
' 2>&1
echo host_rc=$?
echo '=== done ==='
