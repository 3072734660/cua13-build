echo "=== LOAD DISKIMAGESIOD WRAPPER ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskimagesiod.plist
H=/var/mobile/round43_com.macwsguide.macos-diskimagesiod.plist
echo "plist lint:"
plutil -lint "$H" 2>&1
sudo -n cp "$H" "$P"
sudo -n chown root:wheel "$P"
sudo -n chmod 644 "$P"
ls -l "$P"
echo "--- before ---"
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -20
sudo -n launchctl load "$P" 2>&1
echo "load_rc=$?"
sleep 2
echo "--- after load ---"
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -20
ps -A -o pid=,etime=,command= 2>/dev/null | grep -i diskimagesiod | head -10
echo "--- err tail ---"
tail -20 /var/jb/var/mobile/com.macwsguide.macos-diskimagesiod.err 2>&1 | tail -15
echo "--- hdiutil create test ---"
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'P=/private/tmp/cua13_r43_test.dmg; rm -f "$P"; hdiutil create -size 5m -fs HFS+ -volname CUA13R43 "$P"; echo rc=$?; ls -l "$P" 2>&1' 2>&1 | tail -20
echo "--- final job state ---"
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -20
ps -A -o pid=,etime=,command= 2>/dev/null | grep -i diskimagesiod | head -10
