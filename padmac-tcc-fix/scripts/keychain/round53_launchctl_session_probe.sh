echo "=== round53 launchctl session context probe (host iOS shell) ==="
command -v launchctl; ls -l /var/jb/usr/bin/launchctl /var/jb/bin/launchctl /bin/launchctl 2>&1 | head -6
echo '--- users / GUI pids ---'
ps -A -o pid=,uid=,command= 2>/dev/null | grep -E 'WindowServer|/Dock.app/Contents/MacOS/Dock|/Finder.app/Contents/MacOS/Finder|/loginwindow' | grep -v grep | head -10
DOCK=$(ps -A -o pid=,command= 2>/dev/null | awk '/\/Dock.app\/Contents\/MacOS\/Dock/ && !/awk/ {print $1; exit}')
WS=$(ps -A -o pid=,command= 2>/dev/null | awk '/\/WindowServer( |$)/ && !/awk/ {print $1; exit}')
echo "DOCK=$DOCK WS=$WS"
echo '--- asuser 501 id ---'
timeout 10 sudo -n launchctl asuser 501 /usr/bin/id 2>&1 | head -5; echo asuser501_inner_rc=${PIPESTATUS[0]}
echo '--- asuser 0 id ---'
timeout 10 sudo -n launchctl asuser 0 /usr/bin/id 2>&1 | head -5; echo asuser0_inner_rc=${PIPESTATUS[0]}
echo '--- bsexec Dock id ---'
if [ -n "$DOCK" ]; then timeout 10 sudo -n launchctl bsexec "$DOCK" /usr/bin/id 2>&1 | head -5; echo bsexec_dock_inner_rc=${PIPESTATUS[0]}; fi
echo '--- bsexec WindowServer id ---'
if [ -n "$WS" ]; then timeout 10 sudo -n launchctl bsexec "$WS" /usr/bin/id 2>&1 | head -5; echo bsexec_ws_inner_rc=${PIPESTATUS[0]}; fi
echo '--- launchctl help tiny ---'
sudo -n launchctl help 2>&1 | head -15
echo '=== done ==='
