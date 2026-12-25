echo "=== round57 stop mds crash loop by unloading mds wrapper (keep mds_stores) ==="
sudo -n launchctl unload /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds.plist 2>&1; echo unload_rc=$?
sleep 1
sudo -n launchctl list 2>&1 | grep -Ei 'mds' | head -10
ps -A -o pid=,etime=,command= | grep -E 'Support/mds|mds_stores' | grep -v grep | head -10
echo '--- newest mds report name ---'
sudo -n ls -t /private/var/mobile/Library/Logs/CrashReporter/mds-*.ips 2>/dev/null | head -2
