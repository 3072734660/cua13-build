echo "=== DISK STABILITY AFTER LIBMACHOOK FIX ==="
date
ls -t /private/var/mobile/Library/Logs/CrashReporter/diskmanagementd-*.ips 2>/dev/null | head -4
sudo -n launchctl list 2>&1 | grep -E 'macwsguide.macos-diskmanagementd' || true
for i in 1 2 3; do
  timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil info disk0 >/dev/null; echo info_rc=$?' 2>&1 | tail -1
  sleep 1
done
sudo -n launchctl list 2>&1 | grep -E 'macwsguide.macos-diskmanagementd' || true
echo "--- latest crash after runs ---"
ls -t /private/var/mobile/Library/Logs/CrashReporter/diskmanagementd-*.ips 2>/dev/null | head -4
echo "--- networksetup listallhardwareports rc ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallhardwareports >/dev/null; echo hw_rc=$?' 2>&1 | tail -1
