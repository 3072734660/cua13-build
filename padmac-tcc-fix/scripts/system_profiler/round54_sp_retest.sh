echo "=== round54 system_profiler after reporter trustcache ==="
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
system_profiler -listDataTypes >/private/tmp/sp54b_out.txt 2>/private/tmp/sp54b_err.txt; rc=$?; echo list_rc=$rc
wc -c /private/tmp/sp54b_out.txt /private/tmp/sp54b_err.txt
head -25 /private/tmp/sp54b_out.txt
echo --- last lines ---; tail -8 /private/tmp/sp54b_out.txt
' 2>&1
echo host_rc=$?
echo '=== done ==='
