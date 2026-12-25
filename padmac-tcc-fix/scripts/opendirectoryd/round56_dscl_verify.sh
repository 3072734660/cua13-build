echo "=== round56 dscl real verification after opendirectoryd shim wrapper ==="
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo --- dscl list /Users ---
dscl . -list /Users >/private/tmp/r56_dscl_users.txt 2>/private/tmp/r56_dscl_users_err.txt; echo dscl_rc=$?
wc -l -c /private/tmp/r56_dscl_users.txt /private/tmp/r56_dscl_users_err.txt
head -5 /private/tmp/r56_dscl_users.txt; tail -5 /private/tmp/r56_dscl_users.txt
echo --- dscl read root ---
dscl . -read /Users/root RecordName UniqueID PrimaryGroupID NFSHomeDirectory 2>&1; echo read_rc=$?
echo --- dscl list Groups first lines ---
dscl . -list /Groups >/private/tmp/r56_dscl_groups.txt 2>/private/tmp/r56_dscl_groups_err.txt; echo groups_rc=$?
wc -l -c /private/tmp/r56_dscl_groups.txt /private/tmp/r56_dscl_groups_err.txt
head -5 /private/tmp/r56_dscl_groups.txt
echo --- dscacheutil -q user ---
dscacheutil -q user >/private/tmp/r56_dscacheutil.txt 2>/private/tmp/r56_dscacheutil_err.txt; echo dscacheutil_rc=$?
wc -l -c /private/tmp/r56_dscacheutil.txt /private/tmp/r56_dscacheutil_err.txt
head -12 /private/tmp/r56_dscacheutil.txt
echo --- id root ---
id root 2>&1; echo id_rc=$?
' 2>&1
echo host_rc=$?
echo '--- od state after verification ---'
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -5
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
echo '--- newest od crash ---'; ls -t /private/var/mobile/Library/Logs/CrashReporter/opendirectoryd-*.ips 2>/dev/null | head -3
echo '=== done ==='

