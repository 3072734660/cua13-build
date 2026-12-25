echo "=== round52 securityd stub 0x10009e160 / auth_got 0x1000bc9a0 fixup import ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dyld_info -arch arm64e -fixups /usr/sbin/securityd 2>&1 | grep -Ei "0x1000bc9a0|bc9a0" | head -10; echo ---imports around?---; dyld_info -arch arm64e -fixups /usr/sbin/securityd 2>/dev/null | head -5' 2>&1
echo host_rc=$?
echo '=== done ==='
