echo "=== round60 test legacy voices Fred/Albert with subprocess timeout ==="
timeout 50 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round60_say_voices_test.py' 2>&1
echo host_rc=$?
ps -A -o pid=,etime=,command= | grep -E '/usr/bin/say|round60_say_voices' | grep -v grep | head -5
echo '=== done ==='
