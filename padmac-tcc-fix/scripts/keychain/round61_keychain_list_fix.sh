echo "=== round61 try set keychain search list to existing login keychain ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
K=/Users/root/Library/Keychains/login.keychain-db
security list-keychains -s "$K" 2>&1; echo set_list_rc=$?
security list-keychains 2>&1 | head -5
security default-keychain -s "$K" 2>&1; echo set_default_rc=$?
security default-keychain 2>&1 | head -3
echo --- retry create in tmp ---
K2=/private/tmp/r61_test3.keychain-db
rm -f "$K2"
security create-keychain -p r61pass "$K2" 2>&1; echo create_rc=$?
ls -l "$K2" 2>&1 | head -1
rm -f "$K2"
echo --- retry add default ---
security add-generic-password -A -s cua13.r61.listtest -a cua13-r61 -w r61pass 2>&1; echo add_rc=$?
' 2>&1
echo host_rc=$?
echo '=== done ==='
