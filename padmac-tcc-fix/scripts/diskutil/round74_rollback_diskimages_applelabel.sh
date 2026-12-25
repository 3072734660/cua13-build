echo "=== round74 rollback diskimagesiod replacement and restore system job ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.apple.diskimagesiod.plist
sudo -n launchctl unload "$P" 2>&1; echo unload_our_rc=$?
sudo -n rm -f "$P"; echo removed_our=$?
sudo -n launchctl load /System/Library/LaunchDaemons/com.apple.diskimagesiod.plist 2>&1; echo reload_system_rc=$?
sleep 1
echo '--- state after restore ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod|diskmanagementd|diskarbitration|mds|opendirectory' | head -20
ps -A -o pid=,etime=,command= | grep -E 'diskimagesiod|diskmanagementd|diskarbitrationd|Support/mds|mds_stores|/usr/libexec/opendirectoryd' | grep -v grep | head -15
echo '--- diskutil still rc0? ---'
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil list >/dev/null; echo diskutil_rc=$?' 2>&1 | tail -3
echo '=== done ==='
