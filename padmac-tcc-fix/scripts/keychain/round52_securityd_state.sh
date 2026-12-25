echo "=== round52 securityd state after csparser trustcache ==="
ps -A -o pid=,ppid=,etime=,stat=,command= | grep -E 'securityd|trustd|/security( |$)|security add-' | grep -v grep | head -20
echo '--- recent securityd crashes ---'
sudo -n ls -lt /private/var/mobile/Library/Logs/CrashReporter/securityd-*.ips 2>/dev/null | head -4
echo '--- boot time / uptime ---'
uptime
echo '--- csparser trustcache check ---'
for h in 6d6f72d8ec47453066d8a577f841cc0a912130b9 982017ebe53dc643b351caac95a2bca94ce6ee2d; do echo -n "$h "; sudo -n /var/jb/usr/bin/jbctl trustcache info 2>/dev/null | grep -ic "$h"; done
echo '=== done ==='
