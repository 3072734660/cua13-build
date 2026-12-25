echo "=== round51 trustcache new CPU MLX binaries and smoke compute ==="
for h in 9671a80257dfff3301e3c675ff32c1e2ff120a7e c4ee7001606746922a006f26483ca6bc1529e14f; do
  sudo -n /var/jb/usr/bin/jbctl trustcache add "$h" 2>&1; echo "trust_add_rc=$?"
done
echo '--- import + CPU compute ---'
timeout 180 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'PYTHONPATH=/private/var/root/Desktop/llm-tools/mlxlib_cpu /private/var/root/Desktop/llm-tools/venv/bin/python -X faulthandler -c "
import time, mlx.core as mx
print(\"version\", mx.__version__, \"default\", mx.default_device(), flush=True)
print(\"metal_available\", mx.metal.is_available(), flush=True)
a = mx.array([1.0,2.0,3.0]); print(\"tolist\", a.tolist(), flush=True)
for name, dt in [(\"float32\", mx.float32), (\"float16\", mx.float16)]:
    a = mx.ones((64,64), dtype=dt); b = mx.ones((64,64), dtype=dt)
    t=time.time(); c = a @ b; mx.eval(c); print(name, \"matmul\", c[0,0].item(), \"sec\", round(time.time()-t,3), flush=True)
x = mx.arange(16, dtype=mx.float32).reshape(4,4); y = mx.exp(x); mx.eval(y); print(\"exp_ok\", y[15].item(), flush=True)
print(\"sum\", mx.sum(mx.ones((1024,), dtype=mx.float32)).item(), flush=True)
print(\"linalg_norm\", mx.linalg.norm(mx.array([3.0,4.0])).item(), flush=True)
print(\"MLX_CPU_COMPUTE_OK\", flush=True)
" 2>&1; echo python_rc=$?' 2>&1
echo host_rc=$?
ps -A -o pid=,command= | grep -E 'llm-tools/(mlxlib|venv)' | grep -v grep | head -5
echo '=== done ==='
