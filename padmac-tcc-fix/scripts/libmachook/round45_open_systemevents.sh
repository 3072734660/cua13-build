echo "=== OPEN SYSTEM EVENTS ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'open "/System/Library/CoreServices/System Events.app"; echo open_rc=$?' 2>&1 | head -20
sleep 3
echo "--- process after open ---"
ps -A -o pid=,etime=,command= 2>/dev/null | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -10 || true
echo "--- osascript after open ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'osascript -e "tell application \"System Events\" to get name of first process"; echo rc=$?' 2>&1 | head -20
echo "--- after osascript process ---"
ps -A -o pid=,etime=,command= 2>/dev/null | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -10 || true
ls -t /private/var/mobile/Library/Logs/CrashReporter/*ystem* 2>/dev/null | head -5
