echo "=== round91 keychain settings: disable timeout/lock-on-sleep ==="
K=/Users/root/Library/Keychains/login.keychain-db
B=/var/jb/var/mobile/macpad_compatfix_20261220/backup
echo '--- backup unlocked clean keychain (outside search list) ---'
sudo -n mkdir -p "$B"
sudo -n cp -p "/var/mnt/rootfs$K" "$B/login.keychain-db.r89-unlocked-clean"
sudo -n ls -l "$B/login.keychain-db.r89-unlocked-clean" | head -1
echo '--- set no timeout / no lock-on-sleep ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
K=/Users/root/Library/Keychains/login.keychain-db
echo "before:"; security show-keychain-info "$K" 2>&1; echo info_rc=$?
security set-keychain-settings "$K" >/private/tmp/r91_set.out 2>/private/tmp/r91_set.err; echo SET_RC=$?; cat /private/tmp/r91_set.out /private/tmp/r91_set.err
echo "after:"; security show-keychain-info "$K" 2>&1; echo info_rc=$?
echo "confirm deleted test item absent:"
security find-generic-password -s cua13.r90.persistprobe -a cua13-r90 "$K" >/private/tmp/r91_find.out 2>/private/tmp/r91_find.err; echo FIND_DELETED_RC=$?; cat /private/tmp/r91_find.err | head -2
echo "post-settings write still works:"
SVC=cua13.r91.settingsprobe; ACC=cua13-r91; PW=r91-temp-pass
security add-generic-password -A -s "$SVC" -a "$ACC" -w "$PW" "$K" >/private/tmp/r91_add.out 2>/private/tmp/r91_add.err; echo ADD_RC=$?; cat /private/tmp/r91_add.err | head -3
security find-generic-password -s "$SVC" -a "$ACC" -w "$K" >/private/tmp/r91_find2.out 2>/private/tmp/r91_find2.err; echo FIND_RC=$?; cat /private/tmp/r91_find2.out | head -2
security delete-generic-password -s "$SVC" -a "$ACC" "$K" >/private/tmp/r91_del.out 2>/private/tmp/r91_del.err; echo DELETE_RC=$?; tail -2 /private/tmp/r91_del.out; cat /private/tmp/r91_del.err | head -3
' 2>&1 | tail -45
echo host_wrapper_rc=$?
echo '--- file state ---'
ls -l /var/mnt/rootfs/Users/root/Library/Keychains/login.keychain-db | head -1
echo '=== done ==='
