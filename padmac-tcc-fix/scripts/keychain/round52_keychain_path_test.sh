echo "=== round52 keychain explicit path / unlock / -A tests ==="
SERVICE=cua13.r52.path
ACCOUNT=cua13-r52p
PASSWORD=r52-temp-password
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
P=$(security default-keychain 2>/dev/null | tr -d "\"" | xargs)
echo "P=[$P]"
echo --- info before ---; security show-keychain-info "$P" 2>&1; echo INFO_BEFORE_RC=$?
echo --- unlock empty ---; security unlock-keychain -p "" "$P" 2>&1; echo UNLOCK_RC=$?
echo --- info after unlock ---; security show-keychain-info "$P" 2>&1; echo INFO_AFTER_RC=$?
echo --- add explicit path ---
security add-generic-password -a "$ACCOUNT" -s "$SERVICE" -w "$PASSWORD" "$P" 2>&1; echo ADD_PATH_RC=$?
echo --- add explicit path -A ---
security add-generic-password -A -a "$ACCOUNT" -s "$SERVICE" -w "$PASSWORD" "$P" 2>&1; echo ADD_A_RC=$?
echo --- find explicit path ---
security find-generic-password -a "$ACCOUNT" -s "$SERVICE" -w "$P" 2>&1; echo FIND_PATH_RC=$?
echo --- delete explicit path ---
security delete-generic-password -a "$ACCOUNT" -s "$SERVICE" "$P" 2>&1; echo DELETE_PATH_RC=$?
' 2>&1
echo host_rc=$?
sleep 1
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/securityd' | grep -v grep | head -3
ls -t /private/var/mobile/Library/Logs/CrashReporter/securityd-*.ips 2>/dev/null | head -2
echo '=== done ==='
