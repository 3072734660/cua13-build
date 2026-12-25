echo "=== round52 restart securityd to pick up csparser trust (launchd respawns) ==="
OLD=$(ps -A -o pid=,command= 2>/dev/null | awk '$2=="/usr/libexec/securityd" {print $1; exit}')
echo "old_securityd_pid=$OLD"
if [ -n "$OLD" ]; then sudo -n kill -TERM "$OLD"; echo kill_rc=$?; fi
sleep 2
echo '--- after 2s ---'
ps -A -o pid=,ppid=,etime=,command= | grep -E '/usr/libexec/securityd' | grep -v grep | head -3
sleep 3
echo '--- after 5s ---'
ps -A -o pid=,ppid=,etime=,command= | grep -E '/usr/libexec/securityd' | grep -v grep | head -3
echo '--- uptime ---'; uptime
echo '=== done ==='
