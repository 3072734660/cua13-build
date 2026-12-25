echo "=== round52 after securityd TERM: check launchd state and trigger on-demand ==="
echo '--- ps before ---'; ps -A -o pid=,ppid=,etime=,command= | grep -E '/usr/libexec/securityd' | grep -v grep | head -5
echo '--- launchctl list ---'; sudo -n launchctl list 2>&1 | grep -Ei 'securityd|trustd' | head -10
echo '--- trigger with default-keychain/show-info (short timeout) ---'
timeout 15 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'security default-keychain 2>&1; echo D_RC=$?; security list-keychains 2>&1; echo L_RC=$?; security show-keychain-info /Users/root/Library/Keychains/login.keychain-db 2>&1; echo I_RC=$?' 2>&1
echo '--- ps after trigger ---'; ps -A -o pid=,ppid=,etime=,command= | grep -E '/usr/libexec/securityd' | grep -v grep | head -5
echo '--- launchctl list after ---'; sudo -n launchctl list 2>&1 | grep -Ei 'securityd|trustd' | head -10
echo '=== done ==='
