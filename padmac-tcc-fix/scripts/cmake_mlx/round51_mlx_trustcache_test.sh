echo "=== round51 MLX: add existing ad-hoc CDHashes to trustcache and test import ==="
for h in 82aa2d658498f4e903c9cf876c731c1869c5d355 992ef24ea3f2d90cd50e6b512ed5537f22efe529; do
  echo "--- jbctl trustcache add $h"
  sudo -n /var/jb/usr/bin/jbctl trustcache add "$h" 2>&1; echo "add_rc=$?"
  echo -n 'now present lines: '; sudo -n /var/jb/usr/bin/jbctl trustcache info 2>/dev/null | grep -ic "$h"
done
echo '--- import test (no compute) ---'
timeout 45 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'PYTHONPATH=/private/var/root/Desktop/llm-tools/mlxlib /private/var/root/Desktop/llm-tools/venv/bin/python -c "import mlx.core as mx; print(\"MLX_IMPORT_OK\", getattr(mx, \"__version__\", \"?\"))" 2>&1; echo python_rc=$?' 2>&1
echo "host_timeout_rc=$?"
echo '--- leftovers ---'
ps -A -o pid=,command= | grep -E 'llm-tools/(mlxlib|venv)|import mlx' | grep -v grep | head -10
echo '=== done ==='
