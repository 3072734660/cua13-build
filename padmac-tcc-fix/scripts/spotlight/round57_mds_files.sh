echo "=== round57 check mds wrapper plists and current state ==="
sudo -n ls -l /var/jb/usr/macOS/LaunchDaemons/*mds* 2>&1 | head -10
sudo -n /usr/bin/plutil -p /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds.plist 2>&1 | head -30
sudo -n /usr/bin/plutil -p /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds-index.plist 2>&1 | head -30
