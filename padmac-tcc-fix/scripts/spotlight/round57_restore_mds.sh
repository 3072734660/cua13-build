echo "=== round57 restore mds jobs to prior unloaded state ==="
sudo -n launchctl unload /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds-index.plist 2>&1; echo unload_index_rc=$?
sleep 1
sudo -n launchctl list 2>&1 | grep -Ei 'mds' | head -10
ps -A -o pid=,etime=,command= | grep -E 'Support/mds|mds_stores' | grep -v grep | head -10
echo --- mdutil state after restore ---
timeout 15 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'mdutil -s /' 2>&1 | tail -4
echo '=== done ==='
