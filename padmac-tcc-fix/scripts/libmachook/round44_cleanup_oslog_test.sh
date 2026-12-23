echo "=== CLEANUP OSLOG TEST/TEMP ==="
sudo -n rm -rf /var/mnt/rootfs/private/tmp/round44_ostest_sign
sudo -n rm -f /var/mnt/rootfs/private/tmp/round44_oslog_test.c /var/mnt/rootfs/private/tmp/round44_oslog_test
rm -f /var/mobile/round44_oslog_test.c
echo "--- launchctl opendir after ---"
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -10 || true
echo "--- leftover dscl ---"
ps -A -o pid=,command= 2>/dev/null | grep dscl | grep -v grep | head -5 || true
echo "--- opendir sha ---"
shasum -a 256 /var/mnt/rootfs/usr/libexec/opendirectoryd
