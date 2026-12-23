echo "=== BUILD/RUN OSLOG TEST ==="
sudo -n mkdir -p /var/mnt/rootfs/private/tmp/round44_ostest_sign
sudo -n cp /var/mobile/round44_oslog_test.c /var/mnt/rootfs/private/tmp/round44_oslog_test.c
timeout 120 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'cd /private/tmp && SDK=$(xcrun --show-sdk-path) && echo SDK=$SDK && clang -arch arm64e -isysroot "$SDK" -o round44_oslog_test round44_oslog_test.c; echo cc_rc=$?; ls -l round44_oslog_test' 2>&1 | tail -20
sudo -n cp /var/mnt/rootfs/private/tmp/round44_oslog_test /var/mnt/rootfs/private/tmp/round44_ostest_sign/round44_oslog_test
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh /var/mnt/rootfs/private/tmp/round44_ostest_sign 2>&1 | tail -10
echo "--- run ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/tmp/round44_ostest_sign/round44_oslog_test; echo rc=$?' 2>&1
