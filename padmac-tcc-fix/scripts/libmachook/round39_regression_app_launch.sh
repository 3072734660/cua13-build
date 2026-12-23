echo "=== ROUND39 APP REGRESSION ==="
ps -A -o pid,etime,comm 2>/dev/null | grep -E 'SpringBoard|RunningBoard' | head -10
echo "before Calculator:"
ps -A -o pid,comm 2>/dev/null | grep -i 'Calculator.app/Contents/MacOS/Calculator' || true
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'open -a Calculator; echo open_rc=$?' 2>&1
sleep 3
echo "after Calculator:"
ps -A -o pid,comm 2>/dev/null | grep -i 'Calculator.app/Contents/MacOS/Calculator' || true
PID=$(ps -A -o pid=,comm= 2>/dev/null | awk '/Calculator.app\/Contents\/MacOS\/Calculator/ {print $1; exit}')
if [ -n "$PID" ]; then sudo -n kill -TERM "$PID" || true; sleep 1; fi
echo "after kill:"
ps -A -o pid,comm 2>/dev/null | grep -i 'Calculator.app/Contents/MacOS/Calculator' || true
