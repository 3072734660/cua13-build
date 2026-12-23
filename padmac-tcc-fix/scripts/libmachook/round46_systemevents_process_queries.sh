echo "=== SYSTEM EVENTS PROCESS QUERIES ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to count application processes"; echo capp_rc=$?' 2>&1 | head -15
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to exists process \"Finder\""; echo ex_rc=$?' 2>&1 | head -15
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to get name of process \"Finder\""; echo nm_rc=$?' 2>&1 | head -15
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to get name of every application process"; echo names_rc=$?' 2>&1 | head -30
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to get name of first application process whose frontmost is true"; echo front_rc=$?' 2>&1 | head -15
echo "--- after ---"
ps -A -o pid=,etime=,command= 2>/dev/null | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -10 || true
