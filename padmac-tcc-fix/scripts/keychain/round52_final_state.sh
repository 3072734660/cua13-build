echo "=== round52 final state (Keychain/securityd after csparser trustcache) ==="
echo '--- securityd / trustd / clients ---'
ps -A -o pid=,ppid=,etime=,stat=,command= | grep -E '/usr/libexec/securityd|/usr/libexec/trustd|security (add|find|delete)-generic-password' | grep -v grep | head -10
echo '--- Keychains dir ---'
sudo -n ls -la /var/mnt/rootfs/Users/root/Library/Keychains 2>&1 | head -15
echo '--- latest securityd crash reports ---'
sudo -n ls -lt /private/var/mobile/Library/Logs/CrashReporter/securityd-*.ips 2>/dev/null | head -4
echo '--- trustcache presence ---'
for h in 6d6f72d8ec47453066d8a577f841cc0a912130b9 982017ebe53dc643b351caac95a2bca94ce6ee2d; do echo -n "$h "; sudo -n /var/jb/usr/bin/jbctl trustcache info 2>/dev/null | grep -ic "$h"; done
echo '--- uptime / SpringBoard ---'
uptime
ps -p 84802 -o pid=,comm= | head -2
echo '=== done ==='
