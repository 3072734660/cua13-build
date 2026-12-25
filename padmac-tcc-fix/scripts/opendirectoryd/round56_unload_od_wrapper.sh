echo "=== round56 inspect failed wrapper log and unload/remove it ==="
sudo -n grep -a -c 'padmac-shim' /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err 2>/dev/null | head -2
sudo -n grep -a 'padmac-shim\|Loaded bundle at path\|No modules' /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err 2>/dev/null | tail -5 | cut -c1-250
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-opendirectoryd.plist
if [ -e "$P" ]; then sudo -n launchctl unload "$P" 2>&1 | tail -3; echo unload_rc=$?; sudo -n rm -f "$P"; echo removed_plist; fi
sleep 1
echo '--- launchctl after ---'; sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -10
echo '--- od leftover ---'; ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd|/usr/bin/dscl' | grep -v grep | head -5
echo '--- newest od crash ---'; ls -t /private/var/mobile/Library/Logs/CrashReporter/opendirectoryd-*.ips 2>/dev/null | head -3
echo '=== done ==='
