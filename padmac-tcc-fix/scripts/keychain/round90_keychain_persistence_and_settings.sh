echo "=== round90 keychain unlock persistence + settings probe ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
K=/Users/root/Library/Keychains/login.keychain-db
echo "--- new process status ---"
security show-keychain-info "$K" >/private/tmp/r90_info.out 2>/private/tmp/r90_info.err; echo INFO_RC=$?; cat /private/tmp/r90_info.out /private/tmp/r90_info.err
security list-keychains >/private/tmp/r90_list.out 2>/private/tmp/r90_list.err; echo LIST_RC=$?; cat /private/tmp/r90_list.out /private/tmp/r90_list.err | head -8
echo "--- second isolated write/read/delete ---"
SVC=cua13.r90.persistprobe
ACC=cua13-r90
PW=r90-temp-pass
security add-generic-password -A -s "$SVC" -a "$ACC" -w "$PW" "$K" >/private/tmp/r90_add.out 2>/private/tmp/r90_add.err; echo ADD_RC=$?; cat /private/tmp/r90_add.err | head -4
security find-generic-password -s "$SVC" -a "$ACC" -w "$K" >/private/tmp/r90_find.out 2>/private/tmp/r90_find.err; echo FIND_RC=$?; cat /private/tmp/r90_find.out /private/tmp/r90_find.err | head -4
security delete-generic-password -s "$SVC" -a "$ACC" "$K" >/private/tmp/r90_del.out 2>/private/tmp/r90_del.err; echo DELETE_RC=$?; cat /private/tmp/r90_del.out /private/tmp/r90_del.err | head -8
echo "--- settings help ---"
security help set-keychain-settings 2>&1 | head -40
' 2>&1 | tail -70
echo host_wrapper_rc=$?
echo '=== done ==='
