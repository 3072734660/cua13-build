echo "=== round58 diskmanagementd/diskarbitration state after reload ==="
sudo -n launchctl list 2>&1 | grep -Ei 'disk' | head -20
ps -A -o pid=,etime=,stat=,command= | grep -Ei 'diskmanagementd|diskarbitrationd' | grep -v grep | head -10
echo '--- diskmanagementd err tail ---'
sudo -n tail -20 /var/jb/var/mobile/macos-diskmanagementd.err 2>&1 | cut -c1-350
echo '--- diskmanagementd out tail ---'
sudo -n tail -10 /var/jb/var/mobile/macos-diskmanagementd.out 2>&1 | cut -c1-350
echo '--- diskutil list retry ---'
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil list 2>&1 | head -8; echo diskutil_rc=${PIPESTATUS[0]}' 2>&1
sleep 1
echo '--- after retry launchctl/ps ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|diskarbitration' | head -10
ps -A -o pid=,etime=,stat=,command= | grep -Ei 'diskmanagementd|diskarbitrationd' | grep -v grep | head -10
echo '=== done ==='
