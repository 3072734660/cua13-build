echo "=== round59 audit wrapper jobs and loaded state ==="
sudo -n ls -1 /var/jb/usr/macOS/LaunchDaemons/ 2>&1 | sort | head -80
echo "--- launchctl list (macwsguide + system relevant) ---"
sudo -n launchctl list 2>&1 | grep -Ei 'macwsguide|opendirectory|disk|mds|network|location|speech|audio|tccd|WindowServer' | head -100
