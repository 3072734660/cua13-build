echo "=== SCUTIL PREFS HELP ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'printf "help\nquit\n" | scutil --prefs /private/tmp/cua13_r36_test_prefs.plist 2>&1 | head -80' 2>&1
echo "[scutil help rc=$?]"
ls -l /var/mnt/rootfs/private/tmp/cua13_r36_test_prefs.plist 2>&1 || true
