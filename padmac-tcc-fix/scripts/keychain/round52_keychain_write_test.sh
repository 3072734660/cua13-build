echo "=== round52 KEYCHAIN WRITE TEST AFTER CSPARSER TRUSTCACHE ==="
SERVICE=cua13.r52.test
ACCOUNT=cua13-r52
PASSWORD=r52-temp-password
echo "--- before find ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c "security find-generic-password -s '$SERVICE' -a '$ACCOUNT' -w; echo FIND_BEFORE_RC=\$?" 2>&1 | tail -5
echo --- add ---
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c "security add-generic-password -s '$SERVICE' -a '$ACCOUNT' -w '$PASSWORD'; echo ADD_RC=\$?" 2>&1 | tail -8
echo "outer_add_rc=$?"
PID=$(ps -A -o pid=,command= 2>/dev/null | awk '/security add-generic-password/ && !/awk/ {print $1; exit}')
if [ -n "$PID" ]; then echo "leftover add pid=$PID (killing)"; sudo -n kill -9 "$PID" || true; fi
sleep 1
echo --- find after ---
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c "security find-generic-password -s '$SERVICE' -a '$ACCOUNT' -w; echo FIND_RC=\$?" 2>&1 | tail -6
echo --- delete ---
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c "security delete-generic-password -s '$SERVICE' -a '$ACCOUNT'; echo DELETE_RC=\$?" 2>&1 | tail -6
echo --- find after delete ---
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c "security find-generic-password -s '$SERVICE' -a '$ACCOUNT' -w; echo FIND_AFTER_DELETE_RC=\$?" 2>&1 | tail -5
echo --- securityd now ---
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/securityd' | grep -v grep | head -3
ls -t /private/var/mobile/Library/Logs/CrashReporter/securityd-*.ips 2>/dev/null | head -3
echo '=== done ==='
