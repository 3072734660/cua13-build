echo "=== round55 dscl/opendirectoryd current state after trustcache fixes ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
ps -A -o pid=,etime=,command= | grep -E "opendirectoryd|/usr/bin/dscl" | grep -v grep | head -10
echo --- dscl list users ---
timeout 15 dscl . -list /Users >/private/tmp/r55_dscl_out.txt 2>/private/tmp/r55_dscl_err.txt; rc=$?; echo dscl_rc=$rc
wc -c /private/tmp/r55_dscl_out.txt /private/tmp/r55_dscl_err.txt
head -8 /private/tmp/r55_dscl_out.txt; head -8 /private/tmp/r55_dscl_err.txt
echo --- opendirectory files ---
ls -l /usr/libexec/opendirectoryd /System/Library/OpenDirectory /System/Library/OpenDirectory/Modules 2>&1 | head -20
' 2>&1
echo host_rc=$?
echo '--- latest opendirectoryd crashes ---'
sudo -n ls -lt /private/var/mobile/Library/Logs/CrashReporter/opendirectoryd-*.ips 2>/dev/null | head -5
echo '=== done ==='
