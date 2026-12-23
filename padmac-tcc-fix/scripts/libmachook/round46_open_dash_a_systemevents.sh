echo "=== CLEANUP MANUAL SYSTEM EVENTS BEFORE OPEN -A ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'pkill -TERM -x "System Events" 2>/dev/null || true' 2>&1 | tail -2
sleep 1
ps -A -o pid=,etime=,command= 2>/dev/null | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -5 || true
echo "=== OPEN -A VIA WRAPPER/HOSTD ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'open -a "/System/Library/CoreServices/System Events.app"; echo open_rc=$?' 2>&1 | head -20
sleep 3
echo "--- process after open -a ---"
ps -A -o pid=,etime=,command= 2>/dev/null | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -10 || true
echo "--- osascript name / count processes ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to get name"; echo name_rc=$?' 2>&1 | head -12
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to count processes"; echo count_rc=$?' 2>&1 | head -12
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to get name of first process"; echo first_rc=$?' 2>&1 | head -12
