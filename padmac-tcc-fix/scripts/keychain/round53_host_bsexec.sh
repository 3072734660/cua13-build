echo "=== round53 MacWSHost process tree and bsexec probe ==="
ps -A -o pid=,ppid=,command= 2>/dev/null | grep -Ei 'MacWSHost|WindowServer|Dock.app|loginwindow' | grep -v grep | head -20
MW=$(ps -A -o pid=,command= 2>/dev/null | awk '/MacWSHost/ && !/awk/ {print $1; exit}')
echo "MW=[$MW]"
echo '--- children of MacWSHost ---'
if [ -n "$MW" ]; then ps -A -o pid=,ppid=,command= 2>/dev/null | awk -v p="$MW" '$2==p {print}' | head -20; fi
echo '--- host launchctl bsexec MacWSHost id ---'
if [ -n "$MW" ]; then timeout 10 sudo -n /var/jb/usr/bin/launchctl bsexec "$MW" /usr/bin/id 2>&1 | head -5; echo bsexec_mw_rc=${PIPESTATUS[1]}; fi
echo '--- host launchctl asuser 501 explicit output ---'
timeout 10 sudo -n /var/jb/usr/bin/launchctl asuser 501 /usr/bin/id 2>&1 | head -5; echo asuser_rc=${PIPESTATUS[0]}
echo '=== done ==='
