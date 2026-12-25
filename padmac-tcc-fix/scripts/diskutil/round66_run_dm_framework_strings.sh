echo "=== round66 actual DiskManagement.framework service strings ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round66_dm_framework_strings.py' 2>&1
echo host_rc=$?
