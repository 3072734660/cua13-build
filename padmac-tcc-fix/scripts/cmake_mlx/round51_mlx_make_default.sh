echo "=== round51 make CPU MLX the default mlxlib and venv import path ==="
timeout 90 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
set -e
cd /private/var/root/Desktop/llm-tools
if [ -d mlxlib ] && [ ! -L mlxlib ]; then mv mlxlib mlxlib_metal_wheel_0.29.3; echo moved_old_to_mlxlib_metal_wheel_0.29.3; fi
ln -sfn mlxlib_cpu mlxlib
ls -ld mlxlib mlxlib_cpu mlxlib_metal_wheel_0.29.3
P=/private/var/root/Desktop/llm-tools/venv/lib/python3.13/site-packages/mlx_cpu.pth
if [ ! -e "$P" ]; then printf "%s\n" /private/var/root/Desktop/llm-tools/mlxlib_cpu > "$P"; fi
cat "$P"
echo --- imports available to venv without PYTHONPATH ---
venv/bin/python - <<"PY"
import mlx, mlx.core as mx
print("mlx file", mlx.__file__)
print("version", mx.__version__, "default", mx.default_device(), "metal_available", mx.metal.is_available())
a=mx.ones((32,32), dtype=mx.float32); b=a@a; mx.eval(b); print("default_import_matmul", b[0,0].item())
print("MLX_DEFAULT_CPU_OK")
PY
' 2>&1
echo host_rc=$?
echo '=== done ==='
