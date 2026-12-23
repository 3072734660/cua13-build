echo "=== SCUTIL PREFS INSPECT ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'printf "list\nlist /\nget /\nd.show\nquit\n" | scutil --prefs /private/tmp/cua13_r36_minprefs.plist' > /var/mobile/round36_scutil_inspect.log 2>&1
echo "rc=$?"
cat /var/mobile/round36_scutil_inspect.log
