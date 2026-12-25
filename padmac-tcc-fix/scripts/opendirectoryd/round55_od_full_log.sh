echo "=== round55 capture full opendirectoryd stderr and summarize failures ==="
timeout 15 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug /usr/libexec/opendirectoryd >/private/tmp/r55_od_stdout.log 2>/private/tmp/r55_od_stderr.log
echo od_exit_rc=$?
' 2>&1
echo outer_rc=$?
echo '--- sizes ---'
sudo -n wc -l -c /var/mnt/rootfs/private/tmp/r55_od_stderr.log /var/mnt/rootfs/private/tmp/r55_od_stdout.log 2>&1
echo '--- failure-ish lines ---'
sudo -n grep -Ein 'fail|error|unable|abort|invalid|unable to load|unable to open|no such' /var/mnt/rootfs/private/tmp/r55_od_stderr.log 2>/dev/null | tail -40 | cut -c1-350
echo '--- last 35 lines ---'
sudo -n tail -35 /var/mnt/rootfs/private/tmp/r55_od_stderr.log 2>/dev/null | cut -c1-400
echo '--- leftovers ---'
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
echo '=== done ==='
