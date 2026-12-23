echo "=== ROLLBACK CONFIGD WRAPPER ==="
PL=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-configd.plist
sudo -n launchctl unload "$PL" 2>&1 || true
sudo -n rm -f "$PL"
sudo -n rm -f /var/mobile/com.macwsguide.macos-configd.plist
sudo -n launchctl list 2>&1 | grep -Ei 'macwsguide.macos-configd' || true
ls -l "$PL" 2>&1 || true
echo "[rollback done]"
