echo "=== round61 try add with -A and explicit keychain path ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
security add-generic-password -A -s cua13.r61.test -a cua13-r61 -w r61-temp-pass /Users/root/Library/Keychains/login.keychain-db 2>&1; echo ADD_A_RC=$?
security find-generic-password -s cua13.r61.test -a cua13-r61 -w /Users/root/Library/Keychains/login.keychain-db 2>&1 | head -3; echo FIND_RC=${PIPESTATUS[0]}
security delete-generic-password -s cua13.r61.test -a cua13-r61 /Users/root/Library/Keychains/login.keychain-db 2>&1 | head -3; echo DEL_RC=${PIPESTATUS[0]}
' 2>&1
echo host_rc=$?
echo '=== done ==='
