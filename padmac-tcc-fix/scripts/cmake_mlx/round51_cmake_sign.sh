echo "=== round51 sign CMake 3.31.6 tree and trustcache ==="
echo '--- before hashes ---'
for n in cmake ctest cpack ccmake; do echo -n "$n "; sudo -n /var/jb/usr/bin/ldid -h "/var/mnt/rootfs/opt/local/libexec/cmake-3.31.6/cmake/data/bin/$n" 2>/dev/null | grep 'CDHash=' | head -1; done
timeout 300 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh /var/mnt/rootfs/opt/local/libexec/cmake-3.31.6 > /var/mobile/round51_sign_cmake.log 2>&1
rc=$?; echo "sign_rc=$rc"
wc -l /var/mobile/round51_sign_cmake.log
tail -25 /var/mobile/round51_sign_cmake.log
echo '--- after hashes ---'
for n in cmake ctest cpack ccmake; do echo -n "$n "; sudo -n /var/jb/usr/bin/ldid -h "/var/mnt/rootfs/opt/local/libexec/cmake-3.31.6/cmake/data/bin/$n" 2>/dev/null | grep 'CDHash=' | head -1; done
echo '--- tool versions after sign ---'
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'for n in cmake ctest cpack ccmake; do echo ---$n; /usr/local/bin/$n --version 2>&1 | head -2; echo rc=${PIPESTATUS[0]}; done' 2>&1
echo "host_rc=$?"
echo '=== done ==='
