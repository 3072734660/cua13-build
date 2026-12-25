echo "=== round61 try dedicated password-protected keychain ==="
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
K=/private/tmp/r61_test.keychain-db
rm -f "$K"
echo --- current keychains ---
security list-keychains 2>&1 | head -10
security default-keychain 2>&1 | head -5
echo --- create ---
security create-keychain -p r61pass "$K" 2>&1; echo create_rc=$?
ls -l "$K" 2>&1 | head -2
echo --- unlock ---
security unlock-keychain -p r61pass "$K" 2>&1; echo unlock_rc=$?
security show-keychain-info "$K" 2>&1 | head -4
echo --- add to new keychain ---
security add-generic-password -k "$K" -a r61acct -s r61svc -w r61secret 2>&1; echo add_rc=$?
echo --- find in new keychain ---
security find-generic-password -k "$K" -a r61acct -s r61svc -w 2>&1 | head -4; echo find_rc=${PIPESTATUS[0]}
echo --- delete item and keychain ---
security delete-generic-password -k "$K" -a r61acct -s r61svc 2>&1 | head -3; echo delitem_rc=${PIPESTATUS[0]}
security delete-keychain "$K" 2>&1; echo delkc_rc=$?
' 2>&1
echo host_rc=$?
echo '--- leftover keychain file? ---'
sudo -n ls -l /var/mnt/rootfs/private/tmp/r61_test.keychain-db 2>&1 | head -2
echo '=== done ==='
