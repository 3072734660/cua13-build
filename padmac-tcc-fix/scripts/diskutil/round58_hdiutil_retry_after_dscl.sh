echo "=== round58 hdiutil create retry after dscl/dscacheutil fix ==="
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
rm -f /private/tmp/r58_test.dmg
hdiutil create -size 1m -fs HFS+ -volname R58Test /private/tmp/r58_test.dmg >/private/tmp/r58_hdi.out 2>/private/tmp/r58_hdi.err; rc=$?
echo create_rc=$rc
wc -c /private/tmp/r58_hdi.out /private/tmp/r58_hdi.err
head -10 /private/tmp/r58_hdi.out; head -10 /private/tmp/r58_hdi.err
ls -l /private/tmp/r58_test.dmg 2>&1
echo --- diskutil list ---
diskutil list 2>&1 | head -20
' 2>&1
echo host_rc=$?
echo '--- cleanup temp dmg ---'
sudo -n rm -f /var/mnt/rootfs/private/tmp/r58_test.dmg
echo '=== done ==='
