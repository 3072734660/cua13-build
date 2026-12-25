echo "=== round64 diskmanagementd print diagnostics then unload (keep diskarb+mds) ==="
sudo -n launchctl print system/com.macwsguide.macos-diskmanagementd 2>&1 | grep -Ei 'state =|pid =|path =|program =|mach|service|endpoint|port|active count|last exit' | head -30
echo '--- dm err tail ---'
sudo -n tail -10 /var/jb/var/mobile/macos-diskmanagementd.err 2>&1 | cut -c1-400
echo '--- unload diskmanagementd only ---'
sudo -n launchctl unload /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist 2>&1; echo unload_rc=$?
sleep 1
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|mds|opendirectory' | head -15
ps -A -o pid=,etime=,command= | grep -E 'diskarbitrationd|diskmanagementd|Support/mds|mds_stores|/usr/libexec/opendirectoryd' | grep -v grep | head -10
echo '=== done ==='
