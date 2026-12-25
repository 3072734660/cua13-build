echo "=== round61 keychain env/path probe ==="
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo "HOME=$HOME USER=$USER LOGNAME=$LOGNAME"
id
for d in /Users /Users/root /Users/root/Library /Users/root/Library/Keychains /var/root /var/root/Library /var/root/Library/Keychains; do ls -ld "$d" 2>&1 | head -1; done
echo --- files ---
ls -la /var/root/Library/Keychains 2>&1 | head -20
ls -la /Users/root/Library/Keychains 2>&1 | head -20
echo --- default and search ---
security default-keychain 2>&1 | head -3
security list-keychains 2>&1 | head -5
echo --- create in /var/root ---
K=/var/root/Library/Keychains/r61_test.keychain-db
rm -f "$K"
security create-keychain -p r61pass "$K" 2>&1; echo create_varroot_rc=$?
ls -l "$K" 2>&1 | head -2
echo --- create in /private/tmp no db suffix ---
K2=/private/tmp/r61_test2.keychain
rm -f "$K2"
security create-keychain -p r61pass "$K2" 2>&1; echo create_tmp_rc=$?
ls -l "$K2" 2>&1 | head -2
echo --- cleanup ---
rm -f "$K" /private/tmp/r61_test2.keychain*
' 2>&1
echo host_rc=$?
echo '=== done ==='
