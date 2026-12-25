echo "=== round51 MLX compute smoke after trustcache + 13.4 gate ==="
timeout 120 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'PYTHONPATH=/private/var/root/Desktop/llm-tools/mlxlib /private/var/root/Desktop/llm-tools/venv/bin/python -X faulthandler -c "
import time, mlx.core as mx
print(\"version\", mx.__version__, \"default\", mx.default_device(), flush=True)
print(\"metal dir\", [x for x in dir(mx.metal) if not x.startswith(\"_\")][:60], flush=True)
for what, dtype in [(\"float32\", mx.float32), (\"float16\", mx.float16)]:
    a = mx.ones((64,64), dtype=dtype); b = mx.ones((64,64), dtype=dtype)
    t=time.time(); c = a @ b; mx.eval(c); v = c[0,0].item(); dt=time.time()-t
    print(what, \"matmul\", v, \"time\", round(dt,3), flush=True)
x = mx.arange(16, dtype=mx.float32).reshape(4,4); y = mx.exp(x); mx.eval(y); print(\"exp_ok\", y[15].item(), flush=True)
z = mx.sum(mx.ones((1024,), dtype=mx.float32)); print(\"sum\", z.item(), flush=True)
" 2>&1; echo python_rc=$?' 2>&1
echo "host_timeout_rc=$?"
ps -A -o pid=,command= | grep -E 'llm-tools/(mlxlib|venv)|import mlx' | grep -v grep | head -10
echo '=== done ==='
