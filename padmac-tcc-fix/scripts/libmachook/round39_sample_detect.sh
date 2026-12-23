echo "=== SAMPLE STUCK NETWORKSETUP ==="
PID=$(ps -A -o pid=,command= 2>/dev/null | awk '/networksetup -detectnewhardware/ && !/awk/ {print $1; exit}')
echo "pid=$PID"
if [ -n "$PID" ]; then
  sudo -n sample "$PID" 1 1 -file /var/mobile/round39_sample_networksetup.txt 2>&1 | tail -5
  echo "sample_rc=$?"
  head -60 /var/mobile/round39_sample_networksetup.txt 2>&1
  sudo -n kill -9 "$PID" || true
fi
sleep 1
echo "--- leftover after kill ---"
ps -A -o pid=,command= 2>/dev/null | grep -E 'networksetup -detectnewhardware' | grep -v grep || true
