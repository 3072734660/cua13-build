echo "=== round51 MLX 0.19.3: backup, ad-hoc sign, trustcache, patch gate, import ==="
OLD=/var/mnt/rootfs/private/var/root/Desktop/llm-tools/mlxlib_old
echo '--- disk free before ---'; df -h /var/mnt/rootfs | tail -2
if [ ! -e "$OLD.pre-tc-20261225" ]; then sudo -n cp -a "$OLD" "$OLD.pre-tc-20261225"; echo backup_rc=$?; else echo backup_exists; fi
echo '--- ad-hoc sign old libs ---'
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'codesign --force --sign - /private/var/root/Desktop/llm-tools/mlxlib_old/mlx/core.cpython-313-darwin.so /private/var/root/Desktop/llm-tools/mlxlib_old/mlx/lib/libmlx.dylib 2>&1' 2>&1
echo '--- get CDHash and trustcache add ---'
for f in "$OLD/mlx/core.cpython-313-darwin.so" "$OLD/mlx/lib/libmlx.dylib"; do
  h=$(sudo -n /var/jb/usr/bin/ldid -h "$f" 2>/dev/null | sed -n 's/^CDHash=//p' | head -1 | tr -d '\r\n')
  echo "$f => CDHash=$h"
  if [ -n "$h" ]; then sudo -n /var/jb/usr/bin/jbctl trustcache add "$h" 2>&1; echo add_rc=$?; fi
done
echo '--- copy patched 13.4 gate to old ---'
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'cp -p /private/var/root/Desktop/llm-tools/mlxlib_old/mlx/_os_warning.py /private/var/root/Desktop/llm-tools/mlxlib_old/mlx/_os_warning.py.pre-134-20261225 && cp /private/var/root/Desktop/llm-tools/mlxlib/mlx/_os_warning.py /private/var/root/Desktop/llm-tools/mlxlib_old/mlx/_os_warning.py && echo gate_copied' 2>&1
echo '--- old import + compute test ---'
timeout 120 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'PYTHONPATH=/private/var/root/Desktop/llm-tools/mlxlib_old /private/var/root/Desktop/llm-tools/venv/bin/python -X faulthandler -c "
import time, mlx.core as mx
print(\"version\", mx.__version__, \"default\", mx.default_device(), flush=True)
print(\"available\", mx.metal.is_available(), flush=True)
a = mx.ones((64,64), dtype=mx.float32); b = mx.ones((64,64), dtype=mx.float32)
t=time.time(); c = a @ b; mx.eval(c); print(\"matmul\", c[0,0].item(), round(time.time()-t,3), flush=True)
" 2>&1; echo python_rc=$?' 2>&1
echo host_timeout_rc=$?
ps -A -o pid=,command= | grep -E 'llm-tools/(mlxlib|venv)' | grep -v grep | head -10
echo '=== done ==='
