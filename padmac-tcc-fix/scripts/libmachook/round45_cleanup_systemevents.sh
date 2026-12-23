echo "=== CLEANUP MANUAL SYSTEM EVENTS ==="
PID=$(ps -A -o pid=,command= 2>/dev/null | awk '/System Events.app\/Contents\/MacOS\/System Events/ && !/awk/ {print $1; exit}')
echo "pid=$PID"
if [ -n "$PID" ]; then
  sudo -n kill -TERM "$PID" || true
  sleep 1
  ps -A -o pid=,etime=,command= 2>/dev/null | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -5 || true
fi
echo "--- after cleanup ---"
ps -A -o pid=,command= 2>/dev/null | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -5 || true
echo "--- osascript sys events after cleanup (should be -10810 again) ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'osascript -e "tell application \"System Events\" to get name of first process"; echo rc=$?' 2>&1 | head -10
