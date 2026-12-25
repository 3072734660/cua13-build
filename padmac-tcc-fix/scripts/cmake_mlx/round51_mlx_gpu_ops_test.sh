echo "=== round51 MLX 0.29.3 GPU: device info and minimal ops ==="
timeout 90 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'PYTHONPATH=/private/var/root/Desktop/llm-tools/mlxlib /private/var/root/Desktop/llm-tools/venv/bin/python -X faulthandler -c "
import mlx.core as mx
print(\"device_info\", mx.metal.device_info(), flush=True)
print(\"available\", mx.metal.is_available(), flush=True)
a=mx.array([1.0,2.0,3.0]); print(\"array_created\", a.shape, flush=True)
try: print(\"tolist\", a.tolist(), flush=True)
except Exception as e: print(\"tolist_err\", repr(e), flush=True)
" 2>&1; echo python_rc=$?' 2>&1
echo host_timeout_rc=$?
echo '--- plus simple add in a fresh process ---'
timeout 90 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'PYTHONPATH=/private/var/root/Desktop/llm-tools/mlxlib /private/var/root/Desktop/llm-tools/venv/bin/python -X faulthandler -c "
import mlx.core as mx
a=mx.array([1.0,2.0,3.0]); b=a+1.0; print(\"built add\",flush=True); mx.eval(b); print(\"add\",b.tolist(),flush=True)
" 2>&1; echo python_rc=$?' 2>&1
echo host_timeout_rc=$?
ps -A -o pid=,command= | grep -E 'llm-tools/(mlxlib|venv)' | grep -v grep | head -10
echo '=== done ==='
