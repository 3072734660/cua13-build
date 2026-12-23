echo "=== NETWORKSETUP DETECT AFTER LIBMACHOOK FIX ==="
P=/var/mnt/rootfs/Library/Preferences/SystemConfiguration/preferences.plist
sudo -n cp -p "$P" /var/mobile/preferences_pre_detect_20261224.plist
echo "before:"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallnetworkservices; echo rc=$?' 2>&1
echo "--- detectnewhardware ---"
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -detectnewhardware; echo rc=$?' 2>&1
echo "[detect outer rc=$?]"
echo "--- leftover networksetup? ---"
ps -A -o pid=,stat=,etime=,command= 2>/dev/null | grep -E 'networksetup' | grep -v grep | head -10 || true
echo "--- after: services and wifi ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallnetworkservices; echo svc_rc=$?; networksetup -getinfo "Wi-Fi"; echo wifi_rc=$?' 2>&1 | head -60
echo "--- preferences after ---"
ls -l "$P"
head -30 "$P"
