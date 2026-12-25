echo "=== round66 inspect installed diskmanagementd wrapper plist + domain comparison ==="
sudo -n cat /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist | head -80
echo '--- opendirectoryd print head (for domain warning comparison) ---'
sudo -n launchctl print system/com.macwsguide.macos-opendirectoryd 2>&1 | head -8
echo '--- diskmanagementd currently loaded? ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|diskarbitration|mds' | head -10
