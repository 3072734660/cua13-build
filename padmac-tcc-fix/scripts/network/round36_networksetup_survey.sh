echo "=== NETWORKSETUP SURVEY ==="
sysctl -n kern.boottime 2>/dev/null || true
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'echo ---hardwareports---
networksetup -listallhardwareports 2>&1 | head -60; echo hp_rc=$?
echo ---services---
networksetup -listallnetworkservices 2>&1 | head -30; echo svc_rc=$?
echo ---getinfo---
networksetup -getinfo Wi-Fi 2>&1 | head -20; echo info_rc=$?
echo ---scutil---
scutil --list 2>&1 | head -40; echo scutil_rc=$?
echo ---files---
ls -la /Library/Preferences/SystemConfiguration 2>&1
ls -ld /Library/Preferences/SystemConfiguration/preferences.plist 2>&1
echo ---find candidates---
find /System/Library /Library /private/var/db -maxdepth 5 -name "preferences.plist" 2>/dev/null | head -30
echo ---ifconfig---
/sbin/ifconfig -l 2>&1
scutil --get ComputerName 2>&1; scutil --get LocalHostName 2>&1' 2>&1
echo "[survey rc=$?]"
