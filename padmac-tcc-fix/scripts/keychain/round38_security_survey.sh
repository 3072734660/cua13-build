echo "=== ROUND38 SECURITY SURVEY ==="
sysctl -n kern.boottime 2>/dev/null || true
echo "--- host launchctl security/speech ---"
sudo -n launchctl list 2>&1 | grep -Ei 'securityd|speech|trustd' | head -30
echo "--- host processes securityd ---"
ps -A -o pid,etime,comm 2>/dev/null | grep -Ei 'securityd|speechsynthesis' | head -20
echo "--- security defaults ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'security default-keychain 2>&1; echo default_rc=$?; security list-keychains 2>&1; echo list_rc=$?' 2>&1
echo "--- securityd err tail ---"
tail -30 /var/jb/var/mobile/com.macwsguide.securityd.err 2>&1 | tail -15
echo "--- securityd crash reports ---"
ls -t /private/var/mobile/Library/Logs/CrashReporter/securityd-*.ips 2>/dev/null | head -5
