echo "=== ROUND36 FINAL STATE ==="
sysctl -n kern.boottime 2>/dev/null || true
ls -l /var/mnt/rootfs/Library/Preferences/SystemConfiguration/preferences.plist
cat /var/mnt/rootfs/Library/Preferences/SystemConfiguration/preferences.plist
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -getcomputername; echo getcomputername_rc=$?; networksetup -listallnetworkservices; echo listallnetworkservices_rc=$?' 2>&1
sudo -n launchctl list 2>&1 | grep -Ei 'macwsguide.macos-configd' || true
ls -l /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-configd.plist 2>&1 || true
