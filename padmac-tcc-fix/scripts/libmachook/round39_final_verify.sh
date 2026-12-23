echo "=== ROUND39 FINAL VERIFY ==="
sysctl -n kern.boottime 2>/dev/null || true
ps -A -o pid,etime,comm 2>/dev/null | grep -E 'WindowServer|Finder$|/Dock$|SystemUIServer' | head -10
echo "--- libmachook hashes ---"
shasum -a 256 /var/jb/usr/macOS/lib/libmachook.dylib /var/jb/usr/macOS/lib/libmachook_arm64.dylib
echo "--- run_bash / osascript / basic ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'echo hi; osascript -e "return 1+1"' 2>&1
echo "[basic rc=$?]"
echo "--- networksetup ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallhardwareports | head -12; networksetup -listallnetworkservices; networksetup -getinfo "Wi-Fi" | head -12; echo rc=$?' 2>&1 | head -70
echo "--- diskutil ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil list | head -6; diskutil info disk0 | head -4; echo rc=$?' 2>&1 | head -40
echo "--- recent diskmanagementd crashes ---"
ls -t /private/var/mobile/Library/Logs/CrashReporter/diskmanagementd-*.ips 2>/dev/null | head -2
echo "--- host launchctl state ---"
sudo -n launchctl list 2>&1 | grep -E 'macwsguide.macos-diskmanagementd|macwsguide.macos-mds|macwsguide.macos-configd' | head -20
