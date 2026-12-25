echo "=== round55 opendirectoryd direct start after module trustcache ==="
timeout 12 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug /usr/libexec/opendirectoryd >/private/tmp/r55_od_after.log 2>&1
echo od_exit_rc=$?
' 2>&1
echo outer_rc=$?
echo '--- log tail ---'
sudo -n tail -30 /var/mnt/rootfs/private/tmp/r55_od_after.log 2>/dev/null | cut -c1-400
echo '--- log failures ---'
sudo -n grep -Ein 'fail|error|unable|abort|invalid|no modules' /var/mnt/rootfs/private/tmp/r55_od_after.log 2>/dev/null | tail -25 | cut -c1-350
echo '--- leftover process ---'
PID=$(ps -A -o pid=,command= 2>/dev/null | awk '/\/usr\/libexec\/opendirectoryd/ && !/awk/ {print $1; exit}')
echo "od_pid=[$PID]"
if [ -n "$PID" ]; then echo 'killing temporary direct instance'; sudo -n kill -9 "$PID" || true; sleep 1; fi
echo '--- newest crash ---'; ls -t /private/var/mobile/Library/Logs/CrashReporter/opendirectoryd-*.ips 2>/dev/null | head -3
echo '=== done ==='
