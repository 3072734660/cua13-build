echo "=== round74 try original-label chroot diskimagesiod wrapper (replace dormant system job if needed) ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.apple.diskimagesiod.plist
H=/var/mobile/round74_diskimagesiod_applelabel.plist
echo '--- original path_exists/state ---'
sudo -n ls -l /usr/libexec/diskimagesiod /System/Library/LaunchDaemons/com.apple.diskimagesiod.plist 2>&1 | head -5
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -10
if [ -e "$P" ]; then echo PREEXISTING_PLIST_ABORT; exit 1; fi
sudo -n cp "$H" "$P"; sudo -n chown root:wheel "$P"; sudo -n chmod 644 "$P"
echo '--- try load with existing system job present ---'
sudo -n launchctl load "$P" 2>&1; echo first_load_rc=$?
sleep 1
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -10
ps -A -o pid=,etime=,command= | grep -E 'diskimagesiod' | grep -v grep | head -5
# whatever happened, if no PID, unload original system job path then load ours
if ! ps -A -o pid=,command= | grep -F '/usr/libexec/diskimagesiod' | grep -v grep >/dev/null; then
  echo '--- no pid; unload system job then load ours ---'
  sudo -n launchctl unload /System/Library/LaunchDaemons/com.apple.diskimagesiod.plist 2>&1; echo sys_unload_rc=$?
  sleep 1
  sudo -n launchctl load "$P" 2>&1; echo second_load_rc=$?
  sleep 2
fi
echo '--- after replacement attempt ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -15
ps -A -o pid=,etime=,command= | grep -E 'diskimagesiod' | grep -v grep | head -10
echo '--- hdiutil create ---'
timeout 45 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'rm -f /private/tmp/r74b_test.dmg; hdiutil create -size 5m -fs HFS+ -volname R74BTest /private/tmp/r74b_test.dmg >/private/tmp/r74b_hdi.out 2>/private/tmp/r74b_hdi.err; echo hdi_rc=$?; head -5 /private/tmp/r74b_hdi.err; tail -3 /private/tmp/r74b_hdi.out; ls -l /private/tmp/r74b_test.dmg 2>&1 | head -2' 2>&1 | tail -12
echo '--- final launchctl/ps ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -15
ps -A -o pid=,etime=,command= | grep -E 'diskimagesiod' | grep -v grep | head -10
echo '=== done ==='
