echo "=== round52 read-only sqlite check of default login keychain ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round52_kc_sqlite.py 2>&1; echo py_rc=$?' 2>&1
echo host_rc=$?
echo '--- securityd launchd state ---'
sudo -n launchctl list 2>/dev/null | grep -Ei 'securityd|trustd' | head -10
echo '=== done ==='
