echo "=== round51 extract MLX source and install nanobind/wheel build deps ==="
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
set -e
cd /private/var/root/Desktop/llm-tools
if [ -e mlx-src-0.29.3 ]; then echo source_exists; else mkdir mlx-src-0.29.3; tar -xzf /private/tmp/mlx-src-v0.29.3.tar.gz -C mlx-src-0.29.3 --strip-components=1; fi
ls mlx-src-0.29.3 | head -20
ls -l mlx-src-0.29.3/python/mlx/_os_warning.py
' 2>&1
echo extract_rc=$?
timeout 240 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
cd /private/var/root/Desktop/llm-tools
venv/bin/pip install --no-cache-dir nanobind==2.4.0 wheel --trusted-host pypi.org --trusted-host files.pythonhosted.org 2>&1 | tail -8
venv/bin/pip list 2>/dev/null | grep -Ei "^(setuptools|wheel|nanobind|numpy|packaging) "
' 2>&1
echo deps_rc=$?
echo '=== done ==='
