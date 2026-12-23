echo "=== LAUNCHCTL ASUSER OSASCRIPT TEST ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'ls -l /bin/launchctl /usr/bin/launchctl 2>&1 | head -3' 2>&1 | head -10
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'launchctl asuser 0 /usr/bin/osascript -e "tell application \"System Events\" to count processes"; echo asuser0_rc=$?' 2>&1 | head -15
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'launchctl asuser 501 /usr/bin/osascript -e "tell application \"System Events\" to count processes"; echo asuser501_rc=$?' 2>&1 | head -15
echo "--- plain for comparison ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'osascript -e "tell application \"System Events\" to count processes"; echo plain_rc=$?' 2>&1 | head -15
