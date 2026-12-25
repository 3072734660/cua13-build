echo "=== round51 MLX patch 13.4 gate and test import ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'python3 /private/tmp/round51_patch_mlx_os_warning.py; echo patch_rc=$?; PYTHONPATH=/private/var/root/Desktop/llm-tools/mlxlib /private/var/root/Desktop/llm-tools/venv/bin/python -X faulthandler -c "import mlx.core as mx; print(\"MLX_IMPORT_OK\", getattr(mx, \"__version__\", \"?\")); print(\"DEFAULT_DEVICE\", mx.default_device()); print(\"metal_api\", [x for x in dir(mx) if \"metal\" in x.lower()][:30])" 2>&1; echo python_rc=$?' 2>&1
echo "host_timeout_rc=$?"
ps -A -o pid=,command= | grep -E 'llm-tools/(mlxlib|venv)|import mlx' | grep -v grep | head -10
echo '=== done ==='
