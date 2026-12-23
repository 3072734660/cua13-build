echo "=== CLEANUP OPENDIRECTORYD WRAPPER ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-opendirectoryd.plist
sudo -n launchctl unload "$P" 2>&1 | tail -3
echo "unload_rc=$?"
sudo -n rm -f "$P"
for p in $(ps -A -o pid=,command= 2>/dev/null | awk '/dscl \. -list \/Users|dscl . -list \/Users/ && !/awk/ {print $1}'); do
  echo "kill dscl $p"
  sudo -n kill -9 "$p" 2>&1 || true
done
sleep 1
echo "--- launchctl after ---"
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -20
echo "--- remaining dscl ---"
ps -A -o pid=,stat=,etime=,command= 2>/dev/null | grep -E 'dscl' | grep -v grep | head -20 || true
echo "--- newest opendirectoryd crashes ---"
ls -t /private/var/mobile/Library/Logs/CrashReporter/opendirectoryd-*.ips 2>/dev/null | head -5
echo "--- our log tail ---"
tail -5 /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err 2>/dev/null
