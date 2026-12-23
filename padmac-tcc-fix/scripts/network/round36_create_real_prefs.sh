echo "=== CREATE MINIMAL REAL PREFERENCES.PLIST ==="
P=/Library/Preferences/SystemConfiguration/preferences.plist
HP=/var/mnt/rootfs$P
echo "before:"
ls -l "$HP" 2>&1 || true
if [ -e "$HP" ]; then echo "ERROR: prefs exists; refusing"; exit 1; fi
sudo -n touch "$HP"
sudo -n chown 0:20 "$HP"
sudo -n chmod 644 "$HP"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'printf "d.init\nd.add Version # 1\nset /\ncommit\nquit\n" | scutil --prefs /Library/Preferences/SystemConfiguration/preferences.plist' > /var/mobile/round36_create_prefs.log 2>&1
echo "scutil_rc=$?"
cat /var/mobile/round36_create_prefs.log
ls -l "$HP"
head -20 "$HP"
echo "--- listallhardwareports ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallhardwareports; echo rc=$?' 2>&1 | head -80
echo "--- listallnetworkservices ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallnetworkservices; echo rc=$?' 2>&1 | head -40
echo "--- detectnewhardware ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -detectnewhardware; echo rc=$?' 2>&1 | head -60
echo "--- listallnetworkservices after detect ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'networksetup -listallnetworkservices; echo rc=$?' 2>&1 | head -40
