echo "=== round60 list say voices to find legacy MacinTalk voices ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'say -v "?" 2>/tmp/r60_voices.err | head -60; echo rc=${PIPESTATUS[0]}; wc -l /tmp/r60_voices.err' 2>&1
echo host_rc=$?
