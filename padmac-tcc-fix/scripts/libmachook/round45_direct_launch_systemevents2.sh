echo "=== DIRECT LAUNCH SYSTEM EVENTS (NO NOHUP) ==="
timeout 15 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  '"/System/Library/CoreServices/System Events.app/Contents/MacOS/System Events" >/private/tmp/r45_se2.out 2>/private/tmp/r45_se2.err < /dev/null & echo started=$!; sleep 1' 2>&1 | head -20
sleep 2
echo "--- process after direct launch ---"
ps -A -o pid=,etime=,command= 2>/dev/null | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -10 || true
echo "--- stderr ---"
timeout 10 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'head -30 /private/tmp/r45_se2.err 2>&1' 2>&1 | head -30
echo "--- osascript after direct launch ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'osascript -e "tell application \"System Events\" to get name of first process"; echo rc=$?' 2>&1 | head -20
echo "--- process after osascript ---"
ps -A -o pid=,etime=,command= 2>/dev/null | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -10 || true
