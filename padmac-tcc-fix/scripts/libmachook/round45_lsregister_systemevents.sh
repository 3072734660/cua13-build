echo "=== LSREGISTER SYSTEM EVENTS ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'LSR="/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister"; "$LSR" -f "/System/Library/CoreServices/System Events.app"; echo lsr_rc=$?; "$LSR" -dump 2>/dev/null | grep -i "com.apple.systemevents" | head -5' 2>&1 | head -30
echo "--- osascript System Events after register ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'osascript -e "tell application \"System Events\" to get name of first process"; echo rc=$?' 2>&1 | head -20
echo "--- System Events process? ---"
ps -A -o pid=,etime=,command= 2>/dev/null | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -10 || true
