echo "=== round52 start securityd via launchctl ==="
sudo -n launchctl start com.apple.securityd 2>&1; echo start_rc=$?
sleep 2
ps -A -o pid=,ppid=,etime=,command= | grep -E '/usr/libexec/securityd' | grep -v grep | head -5
sudo -n launchctl list 2>&1 | grep -Ei 'securityd' | head -5
if ! ps -A -o command= | grep -q '^/usr/libexec/securityd'; then echo '--- try kickstart ---'; sudo -n launchctl kickstart system/com.apple.securityd 2>&1; echo kick_rc=$?; sleep 2; ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/securityd' | grep -v grep | head -5; fi
echo '=== done ==='
