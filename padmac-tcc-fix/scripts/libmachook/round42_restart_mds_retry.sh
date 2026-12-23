echo "=== RESTART MDS AFTER LIBMACHOOK FIX ==="
sudo -n launchctl unload /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds.plist 2>&1 || true
sudo -n launchctl unload /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds-index.plist 2>&1 || true
sleep 1
sudo -n launchctl load /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds.plist 2>&1
sudo -n launchctl load /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds-index.plist 2>&1
sleep 3
ps -A -o pid=,etime=,comm= 2>/dev/null | grep -E '/mds$|mds_stores' | head -10
echo "--- mdutil status ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'mdutil -s /' 2>&1
echo "--- mdutil enable ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'mdutil -i on /' 2>&1
echo "--- mdutil status after ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'mdutil -s /' 2>&1
ls -ld /var/mnt/rootfs/.Spotlight-V100 /var/mnt/rootfs/System/Volumes/Data/.Spotlight-V100 2>&1
