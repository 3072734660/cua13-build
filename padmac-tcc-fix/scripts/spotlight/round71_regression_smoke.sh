echo "=== round71 regression smoke after all daemon work ==="
uptime
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd|/usr/libexec/diskarbitrationd|Support/mds|mds_stores|SpringBoard.app/SpringBoard|/usr/libexec/securityd' | grep -v grep | head -12
echo '--- launchctl custom ---'
sudo -n launchctl list 2>&1 | grep -Ei 'macwsguide.macos|diskarbitration|mds|opendirectory' | head -20
echo '--- chroot smoke ---'
timeout 70 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo -n "dscl_users="; dscl . -list /Users 2>/tmp/r71_e1 | wc -l
echo -n "dscache_user_lines="; dscacheutil -q user 2>/tmp/r71_e2 | wc -l
echo -n "sysprof_hw="; system_profiler SPHardwareDataType 2>/tmp/r71_e3 | wc -c
echo -n "networksetup_ports="; networksetup -listallhardwareports 2>/tmp/r71_e4 | wc -l
echo -n "perl="; /usr/bin/perl -e "print 42" 2>/tmp/r71_e5; echo
echo -n "ruby="; /usr/bin/ruby -e "print 42" 2>/tmp/r71_e6; echo
echo -n "osascript="; /usr/bin/osascript -e "return 1+1" 2>/tmp/r71_e7; echo
echo -n "mlx="; /private/var/root/Desktop/llm-tools/venv/bin/python -c "import mlx.core as mx; print(mx.__version__, mx.default_device(), mx.metal.is_available())" 2>/tmp/r71_e8
echo -n "mdutil_state="; mdutil -s / 2>&1 | tr "\n" " " | cut -c1-100; echo
echo -n "diskutil_list_rc="; diskutil list >/dev/null 2>/tmp/r71_e9; echo $?
echo "err_file_sizes:"; wc -c /tmp/r71_e1 /tmp/r71_e2 /tmp/r71_e3 /tmp/r71_e4 /tmp/r71_e5 /tmp/r71_e6 /tmp/r71_e7 /tmp/r71_e8 /tmp/r71_e9 2>&1 | tail -12
' 2>&1
echo host_rc=$?
echo '=== done ==='
