echo "=== round59 run say with arch -arm64e and save full stderr ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round59_say_probe_arm64e.py' 2>&1
echo host_rc=$?
ps -A -o pid=,etime=,command= | grep -E '/usr/bin/say|round59_say_probe' | grep -v grep | head -5
echo '=== done ==='
