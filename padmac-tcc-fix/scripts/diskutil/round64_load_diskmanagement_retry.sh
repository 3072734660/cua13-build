echo "=== round64 retry diskmanagementd with diskarb + mds already stable ==="
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|mds|opendirectory' | head -20
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist
sudo -n launchctl load "$P" 2>&1; echo load_dm_rc=$?
sleep 2
echo '--- after diskmanagementd load ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|mds' | head -20
ps -A -o pid=,etime=,command= | grep -E 'diskarbitrationd|diskmanagementd|Support/mds|mds_stores' | grep -v grep | head -10
echo '--- diskutil list ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil list 2>&1 | head -12; echo diskutil_rc=${PIPESTATUS[0]}' 2>&1 | tail -16
echo '--- state after ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|mds' | head -20
ps -A -o pid=,etime=,command= | grep -E 'diskarbitrationd|diskmanagementd|Support/mds|mds_stores' | grep -v grep | head -10
echo '=== done ==='
