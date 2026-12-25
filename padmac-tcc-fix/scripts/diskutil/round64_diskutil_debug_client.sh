echo "=== round64 diskutil client with OS_ACTIVITY debug (dm loaded temporarily) ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 2
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug diskutil list >/private/tmp/r64_dm_client.out 2>/private/tmp/r64_dm_client.err; echo diskutil_rc=$?
wc -c /private/tmp/r64_dm_client.out /private/tmp/r64_dm_client.err
echo --- key error lines ---
grep -Ei "error|fail|denied|DiskManagement|DASession|DMManager|No such process|not found|invalid" /private/tmp/r64_dm_client.err | tail -25 | cut -c1-500
echo --- err tail ---
tail -8 /private/tmp/r64_dm_client.err | cut -c1-500
' 2>&1 | tail -50
echo '--- unload dm again ---'
sudo -n launchctl unload "$P" 2>&1; echo unload_rc=$?
sleep 1
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|mds|opendirectory' | head -15
echo '=== done ==='
