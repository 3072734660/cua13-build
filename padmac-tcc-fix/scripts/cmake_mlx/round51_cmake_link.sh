echo "=== round51 link CMake into PATH ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
set -e
B=/opt/local/libexec/cmake-3.31.6/cmake/data/bin
for n in cmake ctest cpack ccmake; do
  if [ -e /usr/local/bin/$n ] || [ -L /usr/local/bin/$n ]; then echo "EXISTS /usr/local/bin/$n"; ls -l /usr/local/bin/$n; else ln -s "$B/$n" /usr/local/bin/$n; echo "linked /usr/local/bin/$n"; fi
done
echo --- commands now ---
command -v cmake ctest cpack ccmake
cmake --version | head -3
ctest --version | head -2
cpack --version | head -2
echo --- realpath ---
readlink /usr/local/bin/cmake
ls -l /usr/local/bin/cmake
' 2>&1
echo host_rc=$?
echo '=== done ==='
