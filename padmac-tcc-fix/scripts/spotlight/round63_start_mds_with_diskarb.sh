echo "=== round63 load normal mds (and mds_stores) with diskarb wrapper active ==="
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|mds' | head -15
ps -A -o pid=,etime=,command= | grep -E 'diskarbitrationd|Support/mds|mds_stores' | grep -v grep | head -10
sudo -n launchctl load /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds.plist 2>&1; echo load_mds_rc=$?
sleep 2
echo '--- after mds load ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|mds' | head -15
ps -A -o pid=,etime=,command= | grep -E 'diskarbitrationd|Support/mds|mds_stores' | grep -v grep | head -10
sudo -n launchctl load /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds-index.plist 2>&1; echo load_index_rc=$?
sleep 2
echo '--- after mds_stores load ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|mds' | head -15
ps -A -o pid=,etime=,command= | grep -E 'diskarbitrationd|Support/mds|mds_stores' | grep -v grep | head -10
echo '--- last lines of mds err (no debug now) ---'
sudo -n tail -3 /var/jb/var/mobile/macos-mds.err 2>/dev/null | cut -c1-350
echo '--- mdutil -s / ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'mdutil -s / 2>&1 | head -5; echo mdstatus_rc=${PIPESTATUS[0]}' 2>&1 | tail -6
echo '--- mdutil -s -a ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'mdutil -s -a 2>&1 | head -10' 2>&1 | tail -12
echo '--- state after mdutil ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|mds' | head -15
ps -A -o pid=,etime=,command= | grep -E 'diskarbitrationd|Support/mds|mds_stores' | grep -v grep | head -10
echo '=== done ==='
