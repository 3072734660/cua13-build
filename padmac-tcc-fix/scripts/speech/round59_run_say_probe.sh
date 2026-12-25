echo "=== round59 run say with DYLD_PRINT_LIBRARIES and subprocess timeout ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round59_say_probe.py' 2>&1
echo host_rc=$?
ps -A -o pid=,etime=,command= | grep -E '/usr/bin/say|r59_say_probe' | grep -v grep | head -5
echo '=== done ==='
