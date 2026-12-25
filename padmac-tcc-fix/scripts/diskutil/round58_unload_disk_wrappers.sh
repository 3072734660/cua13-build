echo "=== round58 unload diskmanagementd/diskarbitrationd wrappers to restore baseline ==="
for f in com.macwsguide.diskmanagementd.plist com.macwsguide.macos-diskarbitrationd.plist; do
  P=/var/jb/usr/macOS/LaunchDaemons/$f
  echo "--- $P ---"
  sudo -n launchctl unload "$P" 2>&1; echo unload_rc=$?
done
sleep 1
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|opendirectory' | head -15
ps -A -o pid=,etime=,command= | grep -Ei 'diskarbitrationd|diskmanagementd|/usr/libexec/opendirectoryd' | grep -v grep | head -10
echo '--- diskutil list state after unload ---'
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil list 2>&1 | head -5; echo diskutil_rc=${PIPESTATUS[0]}' 2>&1 | tail -6
echo '--- opendirectoryd still alive? ---'
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectoryd' | head -5
echo '=== done ==='
