echo "=== NETWORKSETUP HELP ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'networksetup -help 2>&1 | head -120
echo ---man---
MANPAGER=cat man networksetup 2>&1 | col -b 2>/dev/null | head -120
echo ---whatis-candidates---
strings /usr/sbin/networksetup 2>/dev/null | grep -Ei "detectnew|newhardware|preferences\.plist|createnetwork|listallhardware" | head -30' 2>&1
echo "[help rc=$?]"
