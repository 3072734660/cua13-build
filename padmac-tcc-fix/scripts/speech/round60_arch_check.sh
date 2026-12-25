echo "=== round60 actual cputype of default / arch -arm64e / arch -arm64 helper ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
PY=/private/var/root/Desktop/llm-tools/venv/bin/python
echo -n "default: "; $PY /private/tmp/round60_self_arch.py 2>&1 | tail -1
echo -n "arch -arm64e: "; /usr/bin/arch -arm64e $PY /private/tmp/round60_self_arch.py 2>&1 | tail -1
echo -n "arch -arm64: "; /usr/bin/arch -arm64 $PY /private/tmp/round60_self_arch.py 2>&1 | tail -1
echo -n "default python file arch: "; file $PY 2>&1 | head -1
' 2>&1
echo host_rc=$?
