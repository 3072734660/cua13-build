echo "=== round74 system diskimagesiod jobs print ==="
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod|diskmanagementd|diskarbitration' | head -20
sudo -n launchctl print system/com.apple.diskimagesiod 2>&1 | head -25
echo '--- ram ---'
sudo -n launchctl print system/com.apple.diskimagesiod.ram 2>&1 | head -15
