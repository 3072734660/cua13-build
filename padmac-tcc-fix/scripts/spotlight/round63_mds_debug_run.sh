echo "=== round63 one-shot debug mds run to capture pre-trap log ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds.plist
B=/var/mobile/round63_macos-mds-orig.plist
H=/var/mobile/round63_mds_debug.plist
sudo -n cp "$P" "$B"; echo backup_rc=$?
sudo -n launchctl unload "$P" 2>&1 || true
sudo -n cp "$H" "$P"; sudo -n chown root:wheel "$P"; sudo -n chmod 644 "$P"
sudo -n rm -f /var/jb/var/mobile/macos-mds.err /var/jb/var/mobile/macos-mds.out
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 3
echo '--- launchctl/ps after 3s ---'
sudo -n launchctl list 2>&1 | grep -Ei 'mds' | head -10
ps -A -o pid=,etime=,command= | grep -E 'Support/mds|mds_stores' | grep -v grep | head -5
echo '--- new err size ---'
sudo -n wc -c /var/jb/var/mobile/macos-mds.err 2>&1
echo '--- err grep fatal/trap/assert/error lines ---'
sudo -n grep -Ei 'fatal|trap|assert|abort|exception|error|fail|not found|no such|denied' /var/jb/var/mobile/macos-mds.err 2>/dev/null | tail -20 | cut -c1-500
echo '--- err last 40 lines (not objc dup) ---'
sudo -n grep -av 'implemented in both' /var/jb/var/mobile/macos-mds.err 2>/dev/null | tail -40 | cut -c1-500
echo '--- unload and restore original plist ---'
sudo -n launchctl unload "$P" 2>&1; echo unload_rc=$?
sudo -n cp "$B" "$P"; echo restore_rc=$?
echo '--- final launchctl mds state ---'
sudo -n launchctl list 2>&1 | grep -Ei 'mds' | head -10
ps -A -o pid=,etime=,command= | grep -E 'Support/mds|mds_stores' | grep -v grep | head -5
echo '=== done ==='
