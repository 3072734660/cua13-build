echo "=== round63 load existing diskarbitrationd wrapper before mds debug ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskarbitrationd.plist
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|mds' | head -10
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 2
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|mds' | head -10
ps -A -o pid=,etime=,command= | grep -Ei 'diskarbitrationd|diskmanagementd|Support/mds' | grep -v grep | head -10
