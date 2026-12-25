echo "=== round67 bootstrap_look_up with diskmanagementd loaded ==="
timeout 45 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
/usr/local/bin/cc -arch arm64e /private/tmp/round67_bootstrap_lookup.c -o /private/tmp/round67_bootstrap_lookup 2>/private/tmp/round67_cc.err
echo cc_rc=$?; head -10 /private/tmp/round67_cc.err
ls -l /private/tmp/round67_bootstrap_lookup 2>&1 | head -2
' 2>&1
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist
sudo -n launchctl load "$P" 2>&1; echo load_dm_rc=$?
sleep 2
echo '--- lookup result ---'
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/tmp/round67_bootstrap_lookup' 2>&1
echo '--- launchctl/ps ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|mds' | head -15
ps -A -o pid=,etime=,command= | grep -E 'diskmanagementd|diskarbitrationd|Support/mds' | grep -v grep | head -10
echo '--- unload dm ---'
sudo -n launchctl unload "$P" 2>&1; echo unload_rc=$?
sleep 1
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|mds' | head -15
echo '=== done ==='
