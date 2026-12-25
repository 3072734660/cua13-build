echo "=== round65 extract DiskManagement/DiskArbitration service-name strings ==="
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round65_dm_service_strings.py' 2>&1
echo host_rc=$?
