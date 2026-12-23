echo "=== TRY CREATE WI-FI NETWORK SERVICE ==="
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -createnetworkservice "Wi-Fi" "Wi-Fi"; echo rc=$?' 2>&1
echo "[create outer rc=$?]"
PID=$(ps -A -o pid=,command= 2>/dev/null | awk '/networksetup -createnetworkservice/ && !/awk/ {print $1; exit}')
if [ -n "$PID" ]; then echo "leftover pid=$PID"; sudo -n kill -9 "$PID" || true; fi
sleep 1
echo "--- service list after ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallnetworkservices; echo svc_rc=$?' 2>&1 | head -30
echo "--- getinfo ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -getinfo "Wi-Fi"; echo getinfo_rc=$?' 2>&1 | head -40
echo "--- prefs head ---"
head -60 /var/mnt/rootfs/Library/Preferences/SystemConfiguration/preferences.plist
