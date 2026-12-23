echo "=== ROUND40 KEYCHAIN WRITE RETRY AFTER LIBMACHOOK FIX ==="
timeout 15 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'security add-generic-password -s cua13.r26.test -a cua13-r26 -w r26-temp-password; echo ADD_RC=$?' 2>&1
echo "[outer add rc=$?]"
PID=$(ps -A -o pid=,command= 2>/dev/null | awk '/security add-generic-password/ && !/awk/ {print $1; exit}')
if [ -n "$PID" ]; then echo "leftover add pid=$PID"; sudo -n kill -9 "$PID" || true; fi
sleep 1
echo "--- find after (short timeout) ---"
timeout 15 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'security find-generic-password -s cua13.r26.test -a cua13-r26 -w; echo FIND_RC=$?' 2>&1 | tail -6
echo "[outer find rc=$?]"
PID=$(ps -A -o pid=,command= 2>/dev/null | awk '/security find-generic-password/ && !/awk/ {print $1; exit}')
if [ -n "$PID" ]; then echo "leftover find pid=$PID"; sudo -n kill -9 "$PID" || true; fi
echo "--- newest securityd crash ---"
ls -t /private/var/mobile/Library/Logs/CrashReporter/securityd-*.ips 2>/dev/null | head -3
