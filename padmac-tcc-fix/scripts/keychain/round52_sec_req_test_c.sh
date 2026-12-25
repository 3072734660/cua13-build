echo "=== round52 native C SecRequirementCreateWithString test ==="
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
cd /private/tmp
/usr/local/bin/cc /private/tmp/round52_sec_req_test.c -framework Security -framework CoreFoundation -o /private/tmp/round52_sec_req_test_c 2>&1 | head -10
echo compile_rc=${PIPESTATUS[0]}
/private/tmp/round52_sec_req_test_c 2>&1; echo run_rc=$?
' 2>&1
echo host_rc=$?
echo '=== done ==='
