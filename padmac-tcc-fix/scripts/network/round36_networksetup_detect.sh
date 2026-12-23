echo "=== NETWORKSETUP DETECT NEW HARDWARE ==="
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -detectnewhardware' 2>&1
echo "[detect rc=$?]"
echo "--- files after ---"
ls -la /var/mnt/rootfs/Library/Preferences/SystemConfiguration 2>&1
echo "--- list hardwares ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallhardwareports; echo rc=$?' 2>&1 | head -80
echo "--- list services ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallnetworkservices; echo rc=$?' 2>&1 | head -40
echo "--- getinfo Wi-Fi ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -getinfo Wi-Fi; echo rc=$?' 2>&1 | head -40
