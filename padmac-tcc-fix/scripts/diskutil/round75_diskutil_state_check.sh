echo "=== round75 diskutil fix persistence check ==="
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagementd|diskarbitration|mds|opendirectory' | head -20
ps -A -o pid=,etime=,%cpu=,command= | grep -E 'diskmanagementd|diskarbitrationd|Support/mds|mds_stores|/usr/libexec/opendirectoryd' | grep -v grep | head -15
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
diskutil list >/private/tmp/r75_dl.out 2>/private/tmp/r75_dl.err; echo diskutil_rc=$?
wc -l -c /private/tmp/r75_dl.out /private/tmp/r75_dl.err
head -3 /private/tmp/r75_dl.out
diskutil info disk0 >/private/tmp/r75_di.out 2>/private/tmp/r75_di.err; echo info_rc=$?; head -4 /private/tmp/r75_di.out
' 2>&1 | tail -16
uptime
ps -p 84802 -o pid=,comm= | head -2
echo '=== done ==='
