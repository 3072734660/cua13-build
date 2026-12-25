echo "=== round51 MLX CPU full compute smoke (correct scalar extraction) ==="
timeout 180 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'PYTHONPATH=/private/var/root/Desktop/llm-tools/mlxlib_cpu /private/var/root/Desktop/llm-tools/venv/bin/python -X faulthandler -c "
import time, mlx.core as mx
print(\"version\", mx.__version__, \"default\", mx.default_device(), \"metal_available\", mx.metal.is_available(), flush=True)
for name, dt in [(\"float32\", mx.float32), (\"float16\", mx.float16)]:
    a = mx.ones((64,64), dtype=dt); b = mx.ones((64,64), dtype=dt)
    t=time.time(); c = a @ b; mx.eval(c); print(name, \"matmul\", c[0,0].item(), \"sec\", round(time.time()-t,3), flush=True)
x = mx.arange(16, dtype=mx.float32).reshape(4,4); y = mx.exp(x); mx.eval(y); print(\"exp_sum\", mx.sum(y).item(), flush=True)
print(\"sum\", mx.sum(mx.ones((1024,), dtype=mx.float32)).item(), flush=True)
n = mx.linalg.norm(mx.array([3.0,4.0])); mx.eval(n); print(\"linalg_norm\", n.item(), flush=True)
print(\"MLX_CPU_COMPUTE_OK\", flush=True)
" 2>&1; echo python_rc=$?' 2>&1
echo host_rc=$?
echo '=== done ==='
