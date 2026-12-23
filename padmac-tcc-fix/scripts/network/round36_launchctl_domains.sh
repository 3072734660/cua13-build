echo "=== LAUNCHCTL DOMAINS ==="
command -v launchctl
ls -l /bin/launchctl /usr/bin/launchctl /var/jb/usr/bin/launchctl 2>&1
echo "--- system/com.apple.configd ---"
sudo -n launchctl print system/com.apple.configd 2>&1 | head -30
echo "--- system/macwsguide.macos-configd ---"
sudo -n launchctl print system/com.macwsguide.macos-configd 2>&1 | head -30
echo "--- user/501/macwsguide.macos-configd ---"
sudo -n launchctl print user/501/com.macwsguide.macos-configd 2>&1 | head -40
