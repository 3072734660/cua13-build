echo "=== SYSTEM EVENTS IMPORTS (PROCESS-RELATED) ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dyld_info -arch arm64e -imports "/System/Library/CoreServices/System Events.app/Contents/MacOS/System Events" 2>&1 | grep -Ei "proc_|RunningApp|Workspace|LS|Process|XPC|Message|RunningBoard|bootstrap" | head -100' 2>&1 | head -120
echo "--- arches ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dyld_info -arch arm64e -platform "/System/Library/CoreServices/System Events.app/Contents/MacOS/System Events" 2>&1 | head -10' 2>&1 | head -20
