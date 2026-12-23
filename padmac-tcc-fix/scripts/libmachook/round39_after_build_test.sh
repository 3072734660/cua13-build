echo "=== AFTER NEW LIBMACHOOK TEST ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'echo hi; id -u' 2>&1
echo "[run_bash rc=$?]"
echo "--- networksetup listallhardwareports ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallhardwareports; echo rc=$?' 2>&1 | head -60
echo "[list hw outer rc=$?]"
echo "--- networksetup listallnetworkservices ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallnetworkservices; echo rc=$?' 2>&1 | head -30
echo "--- diskutil list before kickstart ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'diskutil list | head -8; echo rc=$?' 2>&1 | head -30
