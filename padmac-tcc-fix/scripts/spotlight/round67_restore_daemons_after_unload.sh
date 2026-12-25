echo "=== round67 emergency restore: why custom daemons disappeared; reload opendirectoryd/diskarb/mds ==="
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory|diskarbitration|diskmanagement|mds' | head -20
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd|/usr/libexec/diskarbitrationd|/usr/libexec/diskmanagementd|Support/mds|mds_stores' | grep -v grep | head -15
echo '--- trustcache still has shim hash? ---'
sudo -n /var/jb/usr/bin/jbctl trustcache info 2>/dev/null | grep -ic '8b31d7ee710fe2fad6c906fbae45c0e394165423'
echo '--- load opendirectoryd ---'
sudo -n launchctl load /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-opendirectoryd.plist 2>&1; echo load_od_rc=$?
sleep 2
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectoryd' | head -5
ps -A -o pid=,etime=,command= | grep '/usr/libexec/opendirectoryd' | grep -v grep | head -3
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dscl . -list /Users >/private/tmp/r67_dscl_users.txt 2>/private/tmp/r67_dscl_users.err; echo dscl_rc=$?; wc -l -c /private/tmp/r67_dscl_users.txt /private/tmp/r67_dscl_users.err' 2>&1 | tail -5
echo '--- load diskarb, then mds, mds_stores ---'
sudo -n launchctl load /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskarbitrationd.plist 2>&1; echo load_diskarb_rc=$?
sleep 2
sudo -n launchctl load /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds.plist 2>&1; echo load_mds_rc=$?
sleep 1
sudo -n launchctl load /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds-index.plist 2>&1; echo load_mdsindex_rc=$?
sleep 2
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory|diskarbitration|mds|diskmanagement' | head -20
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd|/usr/libexec/diskarbitrationd|Support/mds|mds_stores' | grep -v grep | head -10
echo '=== done ==='
