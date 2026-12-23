echo "=== AFTER LIBMACHOOK FIX: DISK TEST ==="
sleep 1
sudo -n launchctl list 2>&1 | grep -E 'macwsguide.macos-diskmanagementd' || true
ls -t /private/var/mobile/Library/Logs/CrashReporter/diskmanagementd-*.ips 2>/dev/null | head -3
echo "--- diskutil info disk0 ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil info disk0 | head -15; echo rc=$?' 2>&1 | head -30
echo "--- hdiutil create ---"
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'rm -f /private/tmp/cua13_r39_test.dmg; hdiutil create -size 5m -fs HFS+ -volname CUA13R39 /private/tmp/cua13_r39_test.dmg; echo rc=$?; ls -l /private/tmp/cua13_r39_test.dmg' 2>&1 | tail -25
echo "--- job state after ---"
sudo -n launchctl list 2>&1 | grep -E 'macwsguide.macos-diskmanagementd' || true
