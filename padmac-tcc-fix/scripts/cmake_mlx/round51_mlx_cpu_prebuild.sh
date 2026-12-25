echo "=== round51 MLX CPU build: install cmake into venv, patch source gate, check memory ==="
timeout 120 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
set -e
cd /private/var/root/Desktop/llm-tools
venv/bin/pip install --no-index --no-deps /private/tmp/cmake-wheel-20261225/cmake-3.31.6-py3-none-macosx_10_10_universal2.whl 2>&1 | tail -4
venv/bin/cmake --version | head -2
echo --- patch source gate ---
S=/private/var/root/Desktop/llm-tools/mlx-src-0.29.3/python/mlx/_os_warning.py
if grep -q "(major, minor) < (13, 5)" "$S"; then cp "$S" "$S.pre-134-20261225"; cp /private/var/root/Desktop/llm-tools/mlxlib/mlx/_os_warning.py "$S"; echo source_gate_patched; else echo source_gate_already; fi
grep -n "minor)" "$S" | head -3
echo --- memory before ---
vm_stat | head -8
ps -A -o pid=,pcpu=,rss=,comm= | sort -k3 -nr | head -10
' 2>&1
echo host_rc=$?
echo '=== done ==='
