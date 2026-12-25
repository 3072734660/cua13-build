echo "=== round60 Fred output afinfo ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'wc -c /private/tmp/r60_say_Fred.aiff /private/tmp/r60_say_Albert.aiff; afinfo /private/tmp/r60_say_Fred.aiff 2>&1 | head -25' 2>&1
echo host_rc=$?
