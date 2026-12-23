echo "=== ROUND41 SAY LONG TEST ==="
timeout 120 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'rm -f /private/tmp/cua13_r41_say.aiff; say -o /private/tmp/cua13_r41_say.aiff "Hello from MacPad round 41"; echo say_rc=$?; ls -l /private/tmp/cua13_r41_say.aiff 2>&1' 2>&1 | tail -10
echo "[outer rc=$?]"
echo "--- leftover say ---"
ps -A -o pid=,stat=,etime=,command= 2>/dev/null | grep -E '[/]usr/bin/say |(^| )say -o ' | grep -v grep | head -10 || true
PID=$(ps -A -o pid=,command= 2>/dev/null | awk '/say -o \/private\/tmp\/cua13_r41_say/ && !/awk/ {print $1; exit}')
if [ -n "$PID" ]; then echo "kill leftover say pid=$PID"; sudo -n kill -9 "$PID" || true; fi
echo "--- speech-related processes ---"
ps -A -o pid=,comm= 2>/dev/null | grep -Ei 'speech|synthesis|AUSpeech' | head -20
