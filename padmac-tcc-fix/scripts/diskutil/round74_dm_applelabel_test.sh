echo "=== round74 test diskmanagementd wrapper with original Apple label ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.apple.diskmanagementd.plist
H=/var/mobile/round74_dm_applelabel.plist
if [ -e "$P" ]; then echo PREEXISTING_APPLE_LABEL_PLIST_ABORT; exit 1; fi
echo '--- before launchctl ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|diskarbitration|mds' | head -15
sudo -n cp "$H" "$P"; sudo -n chown root:wheel "$P"; sudo -n chmod 644 "$P"
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 2
echo '--- after load ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|diskarbitration|mds' | head -15
ps -A -o pid=,etime=,command= | grep -E 'diskmanagementd|diskarbitrationd|Support/mds' | grep -v grep | head -10
echo '--- diskutil list ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil list 2>&1 | head -10; echo diskutil_rc=${PIPESTATUS[0]}' 2>&1 | tail -12
echo '--- after diskutil ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|diskarbitration|mds' | head -15
echo '--- cleanup unload/remove ---'
sudo -n launchctl unload "$P" 2>&1; echo unload_rc=$?
sudo -n rm -f "$P"; echo removed=$?
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|diskarbitration|mds' | head -15
echo '=== done ==='
