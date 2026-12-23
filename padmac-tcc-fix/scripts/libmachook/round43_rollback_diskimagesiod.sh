echo "=== ROLLBACK DISKIMAGESIOD WRAPPER ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskimagesiod.plist
sudo -n launchctl unload "$P" 2>&1 | tail -3
echo "unload_rc=$?"
sudo -n rm -f "$P"
sudo -n rm -rf /var/mnt/rootfs/private/tmp/r43_diskimagesiod_sign
sudo -n rm -f /var/mnt/rootfs/private/tmp/cua13_r43_test.dmg
echo "--- launchctl after ---"
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -20
echo "--- plist removed? ---"
ls -l "$P" 2>&1
echo "--- sha of binary vs pre-sign backup ---"
shasum -a 256 /var/mnt/rootfs/usr/libexec/diskimagesiod /var/jb/var/mobile/r43_diskimagesiod_pre_sign 2>&1
echo "--- still hdiutil fail? ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'hdiutil create -size 5m -fs HFS+ -volname RR /private/tmp/r43_no.dmg 2>&1; echo rc=$?' 2>&1 | tail -5
