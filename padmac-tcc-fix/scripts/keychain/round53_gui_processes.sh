echo "=== round53 host GUI process listing and launchctl bsexec test ==="
ps -A -o pid=,ppid=,stat=,etime=,command= 2>/dev/null | grep -Ei 'WindowServer|/Dock.app/|/Finder.app/|loginwindow|SystemUIServer' | grep -v grep | head -20
DOCK=$(ps -A -o pid=,command= 2>/dev/null | awk '/\/Dock.app\/Contents\/MacOS\/Dock/ && !/awk/ {print $1; exit}')
WS=$(ps -A -o pid=,command= 2>/dev/null | awk '/WindowServer/ && !/awk|grep/ {print $1; exit}')
echo "DOCK=[$DOCK] WS=[$WS]"
if [ -n "$DOCK" ]; then echo '--- bsexec Dock id ---'; timeout 10 sudo -n /var/jb/usr/bin/launchctl bsexec "$DOCK" /usr/bin/id 2>&1 | head -5; echo bsexec_dock_rc=${PIPESTATUS[0]}; fi
if [ -n "$WS" ]; then echo '--- bsexec WindowServer id ---'; timeout 10 sudo -n /var/jb/usr/bin/launchctl bsexec "$WS" /usr/bin/id 2>&1 | head -5; echo bsexec_ws_rc=${PIPESTATUS[0]}; fi
echo '--- bsexec via chroot macOS launchctl for comparison ---'
if [ -n "$DOCK" ]; then timeout 10 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c "launchctl bsexec $DOCK /usr/bin/id" 2>&1 | head -5; echo chroot_bsexec_rc=${PIPESTATUS[0]}; fi
echo '=== done ==='
