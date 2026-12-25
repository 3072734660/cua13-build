echo "=== round51 MLX CPU nn/value_and_grad smoke ==="
timeout 180 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python -X faulthandler -c "
import mlx.core as mx, mlx.nn as nn
mx.random.seed(7)
lin = nn.Linear(4, 2)
x = mx.random.normal((8, 4))
y = lin(x); mx.eval(y); print(\"nn_forward\", y.shape, y.dtype, float(y.sum().item()), flush=True)
def loss_fn(m): return mx.mean(m(x) ** 2)
loss, grads = nn.value_and_grad(lin, loss_fn)(lin)
mx.eval(loss, grads)
print(\"nn_loss\", float(loss.item()), \"grad_keys\", len(grads), flush=True)
print(\"MLX_NN_CPU_OK\", flush=True)
" 2>&1; echo python_rc=$?' 2>&1
echo host_rc=$?
echo '--- device stability ---'
uptime
ps -p 84802 -o pid=,comm= | head -2
ps -A -o pid=,command= | grep -E 'llm-tools/(mlxlib|venv)|round51_cmake' | grep -v grep | head -5
echo '=== done ==='
