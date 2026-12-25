echo "=== round53 chroot GUI process listing and bsexec test ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
ps -A -o pid=,ppid=,stat=,etime=,command= 2>/dev/null | grep -Ei "WindowServer|/Dock.app/|/Finder.app/|loginwindow|SystemUIServer" | grep -v grep | head -20
D=$(pgrep -f "/Dock.app/Contents/MacOS/Dock" 2>/dev/null | head -1)
W=$(pgrep -f "WindowServer" 2>/dev/null | head -1)
echo "D=[$D] W=[$W]"
if [ -n "$D" ]; then echo --- chroot bsexec Dock id ---; timeout 10 launchctl bsexec "$D" /usr/bin/id 2>&1 | head -5; echo chroot_bsexec_dock_rc=${PIPESTATUS[0]}; fi
if [ -n "$W" ]; then echo --- chroot bsexec WS id ---; timeout 10 launchctl bsexec "$W" /usr/bin/id 2>&1 | head -5; echo chroot_bsexec_ws_rc=${PIPESTATUS[0]}; fi
' 2>&1
echo host_rc=$?
echo '=== done ==='
