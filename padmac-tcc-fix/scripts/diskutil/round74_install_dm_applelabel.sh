echo "=== round74 install apple-label diskmanagementd wrapper (KeepAlive) and verify diskutil/hdiutil ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.apple.diskmanagementd.plist
H=/var/mobile/round74_dm_applelabel_keepalive.plist
echo '--- before ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|diskarbitration|mds|opendirectory' | head -20
if [ -e "$P" ]; then echo EXISTING_PLIST_ABORT; exit 1; fi
sudo -n cp "$H" "$P"; sudo -n chown root:wheel "$P"; sudo -n chmod 644 "$P"
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 2
echo '--- after load ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|diskarbitration|mds|opendirectory' | head -20
ps -A -o pid=,etime=,command= | grep -E 'diskmanagementd|diskarbitrationd|Support/mds|/usr/libexec/opendirectoryd' | grep -v grep | head -10
echo '--- diskutil list (rc + first lines) ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil list >/private/tmp/r74_diskutil_list.out 2>/private/tmp/r74_diskutil_list.err; echo diskutil_list_rc=$?; wc -l -c /private/tmp/r74_diskutil_list.out /private/tmp/r74_diskutil_list.err; head -6 /private/tmp/r74_diskutil_list.out; head -3 /private/tmp/r74_diskutil_list.err' 2>&1 | tail -15
echo '--- diskutil info disk0 ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil info disk0 2>&1 | head -8; echo diskutil_info_rc=${PIPESTATUS[0]}' 2>&1 | tail -12
echo '--- hdiutil create ---'
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'rm -f /private/tmp/r74_test.dmg; hdiutil create -size 5m -fs HFS+ -volname R74Test /private/tmp/r74_test.dmg >/private/tmp/r74_hdi.out 2>/private/tmp/r74_hdi.err; echo hdi_rc=$?; cat /private/tmp/r74_hdi.err | head -5; cat /private/tmp/r74_hdi.out | tail -3; ls -l /private/tmp/r74_test.dmg 2>&1 | head -2' 2>&1 | tail -12
echo '--- state after diskutil/hdiutil ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|diskarbitration|mds|opendirectory' | head -20
ps -A -o pid=,etime=,command= | grep -E 'diskmanagementd|diskarbitrationd|Support/mds|mds_stores|/usr/libexec/opendirectoryd' | grep -v grep | head -10
echo '=== cleanup temp dmg if created (recorded before) ==='
sudo -n ls -l /var/mnt/rootfs/private/tmp/r74_test.dmg 2>&1 | head -2
echo '=== done ==='
