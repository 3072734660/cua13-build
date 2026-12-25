echo "=== round53 native API Keychain diagnostic ==="
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
cd /private/tmp
/usr/local/bin/cc -arch arm64e -Wno-deprecated-declarations /private/tmp/round53_kc_api_test.c -framework Security -framework CoreFoundation -o /private/tmp/round53_kc_api_test_e 2>/tmp/round53_kc_cc.log
echo compile_rc=$?
tail -8 /tmp/round53_kc_cc.log
/private/tmp/round53_kc_api_test_e 2>&1; echo run_rc=$?
' 2>&1
echo host_rc=$?
sleep 1
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/securityd' | grep -v grep | head -3
ls -t /private/var/mobile/Library/Logs/CrashReporter/securityd-*.ips 2>/dev/null | head -2
echo '=== done ==='
