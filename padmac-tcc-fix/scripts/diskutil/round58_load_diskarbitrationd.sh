echo "=== round58 load existing macws diskarbitrationd wrapper and retest diskutil ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskarbitrationd.plist
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement' | head -10
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 2
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement' | head -10
ps -A -o pid=,etime=,command= | grep -Ei 'diskarbitration|diskmanagementd' | grep -v grep | head -10
echo '--- diskutil list ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil list 2>&1 | head -12; echo diskutil_rc=${PIPESTATUS[0]}' 2>&1
echo '--- state after ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement' | head -10
ps -A -o pid=,etime=,command= | grep -Ei 'diskarbitration|diskmanagementd' | grep -v grep | head -10
ls -t /private/var/mobile/Library/Logs/CrashReporter/diskmanagementd-*.ips 2>/dev/null | head -3
echo '=== done ==='
