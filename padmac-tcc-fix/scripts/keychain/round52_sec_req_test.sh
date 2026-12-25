echo "=== round52 standalone SecRequirementCreateWithString probe ==="
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python -X faulthandler /private/tmp/round52_sec_req_test.py 2>&1; echo python_rc=$?' 2>&1
echo host_rc=$?
ps -A -o pid=,command= | grep round52_sec_req | grep -v grep | head -5
echo '=== done ==='
