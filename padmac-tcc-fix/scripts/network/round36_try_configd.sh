echo "=== TRY MACOS CONFIGD ==="
SRC=/var/mobile/com.macwsguide.macos-configd.plist
DST=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-configd.plist
echo "before:"
sudo -n launchctl list 2>&1 | grep -Ei 'macwsguide.macos-configd' || true
ls -l "$DST" 2>&1 || true
if [ -e "$DST" ]; then echo "ERROR: destination exists"; exit 1; fi
sudo -n cp "$SRC" "$DST"
sudo -n chown 0:0 "$DST"
sudo -n chmod 644 "$DST"
sudo -n launchctl load "$DST" 2>&1
echo "load_rc=$?"
sleep 3
echo "--- job after ---"
sudo -n launchctl list 2>&1 | grep -Ei 'macwsguide.macos-configd|com.apple.configd' | head -20
ps -A -o pid,comm 2>/dev/null | grep -Ei 'configd' | head -20
echo "--- log tail ---"
tail -20 /var/jb/var/mobile/macos-configd.err 2>&1 || true
echo "--- networksetup listallhardwareports ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallhardwareports; echo rc=$?' 2>&1 | head -80
echo "--- networksetup listallnetworkservices ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallnetworkservices; echo rc=$?' 2>&1 | head -40
