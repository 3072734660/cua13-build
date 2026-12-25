echo "=== round65 one-shot debug diskmanagementd to reveal bootstrap_check_in error ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist
B=/var/mobile/round65_diskmanagementd_orig.plist
H=/var/mobile/round65_diskmanagementd_debug.plist
sudo -n cp "$P" "$B"; echo backup_rc=$?
sudo -n launchctl unload "$P" 2>&1 || true
sudo -n cp "$H" "$P"; sudo -n chown root:wheel "$P"; sudo -n chmod 644 "$P"
sudo -n rm -f /var/jb/var/mobile/macos-diskmanagementd.err /var/jb/var/mobile/macos-diskmanagementd.out
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 2
echo '--- state after 2s ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|mds' | head -15
ps -A -o pid=,etime=,command= | grep -E 'diskmanagementd|diskarbitrationd|Support/mds' | grep -v grep | head -10
echo '--- err size and key lines ---'
sudo -n wc -c /var/jb/var/mobile/macos-diskmanagementd.err 2>&1
sudo -n grep -Ei 'bootstrap|error|fail|denied|invalid|port|XPC|service' /var/jb/var/mobile/macos-diskmanagementd.err 2>/dev/null | tail -30 | cut -c1-500
echo '--- err tail 15 ---'
sudo -n tail -15 /var/jb/var/mobile/macos-diskmanagementd.err 2>/dev/null | cut -c1-500
echo '--- unload and restore original ---'
sudo -n launchctl unload "$P" 2>&1; echo unload_rc=$?
sudo -n cp "$B" "$P"; echo restore_rc=$?
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|diskmanagement|mds' | head -15
echo '=== done ==='
