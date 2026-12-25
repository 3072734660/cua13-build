echo "=== round52 compile SecRequirement C test as arm64e (csparser compatible) ==="
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
cd /private/tmp
/usr/local/bin/cc -arch arm64e /private/tmp/round52_sec_req_test.c -framework Security -framework CoreFoundation -o /private/tmp/round52_sec_req_test_e 2>&1 | head -15
echo compile_rc=${PIPESTATUS[0]}
file /private/tmp/round52_sec_req_test_e 2>&1 | head -2
/private/tmp/round52_sec_req_test_e 2>&1; echo run_rc=$?
' 2>&1
echo host_rc=$?
echo '=== done ==='
