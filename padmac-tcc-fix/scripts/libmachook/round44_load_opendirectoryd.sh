echo "=== LOAD OPENDIRECTORYD WRAPPER ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-opendirectoryd.plist
H=/var/mobile/round44_com.macwsguide.macos-opendirectoryd.plist
sudo -n cp "$H" "$P"
sudo -n chown root:wheel "$P"
sudo -n chmod 644 "$P"
ls -l "$P"
echo "--- before ---"
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -20
sudo -n launchctl load "$P" 2>&1
echo "load_rc=$?"
sleep 2
echo "--- after load ---"
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -20
ps -A -o pid=,etime=,command= 2>/dev/null | grep -i opendirectory | head -10
echo "--- err tail ---"
tail -30 /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err 2>&1 | tail -25
echo "--- dscl . -list /Users ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dscl . -list /Users; echo rc=$?' 2>&1 | head -30
echo "--- after dscl state ---"
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -20
ps -A -o pid=,etime=,command= 2>/dev/null | grep -i opendirectory | head -10
