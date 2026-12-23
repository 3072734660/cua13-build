echo "=== SYSTEM EVENTS MINIMAL QUERIES ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to get name"; echo q1_rc=$?' 2>&1 | head -12
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to get version"; echo q2_rc=$?' 2>&1 | head -12
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to count processes"; echo q3_rc=$?' 2>&1 | head -12
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to get name of frontmost process"; echo q4_rc=$?' 2>&1 | head -12
echo "--- JXA ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -l JavaScript -e "Application(\"System Events\").name()"; echo q5_rc=$?' 2>&1 | head -15
echo "--- after ---"
ps -A -o pid=,etime=,command= 2>/dev/null | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -10 || true
