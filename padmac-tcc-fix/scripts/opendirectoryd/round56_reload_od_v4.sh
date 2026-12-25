echo "=== round56 reload opendirectoryd with persistent production v4 wrapper ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-opendirectoryd.plist
H=/var/mobile/round56_od_wrapper_v4.plist
ERR=/var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err
echo '--- before ---'
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -5
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
sudo -n ls -lh "$ERR" 2>&1 | head -2
sudo -n cp "$P" /var/mobile/round56_od_wrapper_v3_loaded.plist
sudo -n launchctl unload "$P" 2>&1; echo unload_rc=$?
sleep 1
OLD=$(ps -A -o pid=,command= | awk '$2=="/usr/libexec/opendirectoryd" {print $1; exit}')
if [ -n "$OLD" ]; then echo "old od still alive pid=$OLD; killing"; sudo -n kill -9 "$OLD" || true; sleep 1; fi
sudo -n rm -f "$ERR" /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.out
sudo -n cp "$H" "$P"; sudo -n chown root:wheel "$P"; sudo -n chmod 644 "$P"
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 2
echo '--- after load ---'
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -5
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
echo '--- new err head/tail and shim count ---'
sudo -n grep -a -c 'padmac-shim' "$ERR" 2>/dev/null | head -1
sudo -n head -5 "$ERR" 2>/dev/null | cut -c1-300
sudo -n tail -5 "$ERR" 2>/dev/null | cut -c1-300
echo '--- dscl quick verify (host timeout) ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dscl . -list /Users >/private/tmp/r56_dscl_v4_users.txt 2>/private/tmp/r56_dscl_v4_users_err.txt; echo dscl_rc=$?; wc -l -c /private/tmp/r56_dscl_v4_users.txt /private/tmp/r56_dscl_v4_users_err.txt; head -3 /private/tmp/r56_dscl_v4_users.txt; dscacheutil -q user >/private/tmp/r56_dscacheutil_v4.txt 2>/private/tmp/r56_dscacheutil_v4_err.txt; echo dscacheutil_rc=$?; wc -l -c /private/tmp/r56_dscacheutil_v4.txt /private/tmp/r56_dscacheutil_v4_err.txt' 2>&1 | head -20
echo '--- state after verify ---'
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -5
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
echo '=== done ==='
