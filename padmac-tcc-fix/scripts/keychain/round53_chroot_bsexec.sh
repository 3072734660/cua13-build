echo "=== round53 chroot macOS launchctl bsexec MacWSHost ==="
timeout 15 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'launchctl bsexec 6247 /usr/bin/id 2>&1; echo inner_rc=$?; launchctl managerpid 2>&1; echo mp_rc=$?' 2>&1
echo host_rc=$?
echo '=== done ==='
