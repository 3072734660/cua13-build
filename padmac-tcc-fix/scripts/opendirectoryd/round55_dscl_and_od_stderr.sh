echo "=== round55 proper dscl retest and opendirectoryd stderr log test ==="
echo '--- dscl (host timeout) ---'
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dscl . -list /Users; echo dscl_rc=$?' 2>&1 | head -15
echo outer_dscl_rc=$?
PID=$(ps -A -o pid=,command= 2>/dev/null | awk '/\/usr\/bin\/dscl/ && !/awk/ {print $1; exit}'); if [ -n "$PID" ]; then echo "leftover dscl pid=$PID"; sudo -n kill -9 "$PID" || true; fi
echo '--- direct opendirectoryd with OS_ACTIVITY_DT_MODE ---'
timeout 10 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug /usr/libexec/opendirectoryd 2>&1' 2>&1 | head -50
echo outer_od_rc=$?
PID=$(ps -A -o pid=,command= 2>/dev/null | awk '/\/usr\/libexec\/opendirectoryd/ && !/awk/ {print $1; exit}'); if [ -n "$PID" ]; then echo "leftover opendirectoryd pid=$PID"; sudo -n kill -9 "$PID" || true; fi
echo '--- newest opendirectoryd crash ---'
ls -t /private/var/mobile/Library/Logs/CrashReporter/opendirectoryd-*.ips 2>/dev/null | head -3
echo '=== done ==='
