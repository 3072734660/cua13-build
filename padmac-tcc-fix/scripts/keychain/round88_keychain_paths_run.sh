echo "=== round88 Keychain API path diagnostic ==="
timeout 80 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
cd /private/tmp
ls -l /private/tmp/round88_keychain_paths_probe.c 2>&1 | head -2
/usr/local/bin/cc -arch arm64e -Wno-deprecated-declarations /private/tmp/round88_keychain_paths_probe.c -framework Security -framework CoreFoundation -o /private/tmp/round88_keychain_paths_probe_e 2>/tmp/round88_kc_cc.log
echo compile_rc=$?
tail -12 /tmp/round88_kc_cc.log
if [ -x /private/tmp/round88_keychain_paths_probe_e ]; then /private/tmp/round88_keychain_paths_probe_e 2>&1; echo run_rc=$?; fi
' 2>&1 | tail -70
echo host_rc=$?
echo '--- post process state ---'
ps -A -o pid=,etime=,command= | grep -E '(/usr/sbin/securityd|/usr/libexec/securityd)' | grep -v grep | head -6
echo '=== done ==='
