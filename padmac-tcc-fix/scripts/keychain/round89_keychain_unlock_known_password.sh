echo "=== round89 Keychain unlock with documented local test password ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
K=/Users/root/Library/Keychains/login.keychain-db
echo "--- before ---"
ls -l "$K" 2>&1 | head -1
out=$(security show-keychain-info "$K" 2>&1); rc=$?; printf '%s\n' "$out" | head -3
echo SHOW_INFO_BEFORE_RC=$rc
echo "--- unlock using local test password ---"
out=$(security unlock-keychain -p macpad-local "$K" 2>&1); rc=$?; printf '%s\n' "$out" | head -4
echo UNLOCK_RC=$rc
echo "--- after unlock ---"
out=$(security show-keychain-info "$K" 2>&1); rc=$?; printf '%s\n' "$out" | head -3
echo SHOW_INFO_AFTER_RC=$rc
SVC=cua13.r89.unlockprobe
ACC=cua13-r89
PW=r89-temp-pass
out=$(security add-generic-password -A -s "$SVC" -a "$ACC" -w "$PW" "$K" 2>&1); rc=$?; printf '%s\n' "$out" | head -5
echo ADD_RC=$rc
out=$(security find-generic-password -s "$SVC" -a "$ACC" -w "$K" 2>&1); rc=$?; printf '%s\n' "$out" | head -3
echo FIND_RC=$rc
out=$(security delete-generic-password -s "$SVC" -a "$ACC" "$K" 2>&1); rc=$?; printf '%s\n' "$out" | head -3
echo DELETE_RC=$rc
echo "--- final status ---"
security show-keychain-info "$K" 2>&1 | head -3
' 2>&1 | tail -40
echo host_wrapper_rc=$?
echo '--- post process state ---'
ps -A -o pid=,etime=,%cpu=,command= | grep -E '(/usr/sbin/securityd|/usr/libexec/securityd)' | grep -v grep | head -6
echo '=== done ==='
