echo "=== round52 fresh temporary keychain full write test ==="
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
K=/private/tmp/round52_test.keychain-db
security delete-keychain "$K" 2>/dev/null || true
rm -f "$K"
echo --- create ---; security create-keychain -p r52keypass "$K" 2>&1; echo CREATE_RC=$?
ls -l "$K" 2>&1
echo --- info ---; security show-keychain-info "$K" 2>&1; echo INFO_RC=$?
echo --- unlock ---; security unlock-keychain -p r52keypass "$K" 2>&1; echo UNLOCK_RC=$?
echo --- add ---; security add-generic-password -a cua13-r52k -s cua13.r52.keychain -w r52-value "$K" 2>&1; echo ADD_RC=$?
echo --- find ---; security find-generic-password -a cua13-r52k -s cua13.r52.keychain -w "$K" 2>&1; echo FIND_RC=$?
echo --- delete item ---; security delete-generic-password -a cua13-r52k -s cua13.r52.keychain "$K" 2>&1; echo DELETE_RC=$?
echo --- delete keychain ---; security delete-keychain "$K" 2>&1; echo DELETE_KEYCHAIN_RC=$?
ls -l "$K" 2>&1 | head -2
' 2>&1
echo host_rc=$?
sleep 1
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/securityd' | grep -v grep | head -3
ls -t /private/var/mobile/Library/Logs/CrashReporter/securityd-*.ips 2>/dev/null | head -2
echo '=== done ==='
