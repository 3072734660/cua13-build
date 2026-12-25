echo "=== round58 final: only opendirectoryd wrapper remains; dscl still works ==="
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|diskarbitration|mds|opendirectory' | head -20
ps -A -o pid=,etime=,command= | grep -Ei 'diskmanagementd|/usr/libexec/diskarbitrationd|Support/mds|mds_stores|/usr/libexec/opendirectoryd' | grep -v grep | head -15
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dscl . -list /Users >/private/tmp/r58_dscl_users.txt 2>/private/tmp/r58_dscl_users_err.txt; echo dscl_rc=$?; wc -l -c /private/tmp/r58_dscl_users.txt /private/tmp/r58_dscl_users_err.txt' 2>&1 | tail -6
uptime
ps -p 84802 -o pid=,comm= | head -2
echo '=== done ==='
