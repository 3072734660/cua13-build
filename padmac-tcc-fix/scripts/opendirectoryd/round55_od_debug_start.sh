echo "=== round55 opendirectoryd OD_DEBUG_MODE startup probe ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
OD_DEBUG_MODE=1 OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug /usr/libexec/opendirectoryd >/private/tmp/r55_od_debug.log 2>&1 &
ODPID=$!
echo odpid=$ODPID
sleep 3
if kill -0 $ODPID 2>/dev/null; then echo ALIVE_AFTER_3S=yes; else echo ALIVE_AFTER_3S=no; fi
echo --- debug log grep ---
grep -Ein "debug mode|debug daemon|kauth|identity|abort|invalid|no modules|fail|exception|trace" /private/tmp/r55_od_debug.log 2>/dev/null | tail -20 | cut -c1-350
echo --- alive process ---; ps -p $ODPID -o pid=,etime=,command= 2>&1 | head -3
kill $ODPID 2>/dev/null
sleep 1
kill -9 $ODPID 2>/dev/null
echo CHILD_STOPPED
' 2>&1
echo outer_rc=$?
echo '--- leftover check ---'
ps -A -o pid=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
echo '=== done ==='
