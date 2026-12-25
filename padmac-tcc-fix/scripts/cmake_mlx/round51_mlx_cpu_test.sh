echo "=== round51 MLX 0.29.3 CPU backend smoke ==="
timeout 150 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'PYTHONPATH=/private/var/root/Desktop/llm-tools/mlxlib /private/var/root/Desktop/llm-tools/venv/bin/python -X faulthandler -c "
import time, mlx.core as mx
print(\"has_cpu\", hasattr(mx,\"cpu\"), getattr(mx,\"cpu\",None), flush=True)
print(\"Device\", mx.Device, flush=True)
try: print(\"cpu_device\", mx.Device(\"cpu\"), flush=True)
except Exception as e: print(\"Device cpu err\",repr(e), flush=True)
try:
    mx.set_default_device(mx.cpu); print(\"default now\", mx.default_device(), flush=True)
except Exception as e: print(\"set_default err\",repr(e), flush=True)
try:
    a=mx.ones((64,64), dtype=mx.float32); b=mx.ones((64,64), dtype=mx.float32)
    t=time.time(); c=a@b; mx.eval(c); print(\"matmul\", c[0,0].item(), round(time.time()-t,3), flush=True)
except Exception as e: print(\"compute err\",type(e).__name__,str(e), flush=True)
" 2>&1; echo python_rc=$?' 2>&1
echo host_timeout_rc=$?
ps -A -o pid=,command= | grep -E 'llm-tools/(mlxlib|venv)' | grep -v grep | head -10
echo '=== done ==='
