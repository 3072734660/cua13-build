echo "=== CHECK PARTIAL SAY AIFF ==="
ls -l /private/tmp/cua13_r41_say.aiff 2>&1
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'afinfo /private/tmp/cua13_r41_say.aiff 2>&1 | head -30' 2>&1
echo "[afinfo rc=$?]"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'afplay /private/tmp/cua13_r41_say.aiff 2>&1; echo afplay_rc=$?' 2>&1 | tail -10
