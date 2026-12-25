echo "=== round51 final verification: CMake + MLX CPU default ==="
timeout 180 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo "--- CMake four tools ---"
for n in cmake ctest cpack ccmake; do command -v $n; $n --version 2>&1 | head -1; echo rc=${PIPESTATUS[0]}; done
echo "--- compiler wrappers ---"
command -v cc c++ ar ranlib
cc --version 2>&1 | head -1
echo "--- MLX default mlxlib path ---"
ls -ld /private/var/root/Desktop/llm-tools/mlxlib /private/var/root/Desktop/llm-tools/mlxlib_cpu /private/var/root/Desktop/llm-tools/mlxlib_metal_wheel_0.29.3
readlink /private/var/root/Desktop/llm-tools/mlxlib
cat /private/var/root/Desktop/llm-tools/venv/lib/python3.13/site-packages/mlx_cpu.pth
echo "--- previous-style PYTHONPATH=.../mlxlib invocation still works ---"
PYTHONPATH=/private/var/root/Desktop/llm-tools/mlxlib /private/var/root/Desktop/llm-tools/venv/bin/python -c "import mlx.core as mx; print(mx.__version__, mx.default_device(), mx.metal.is_available()); a=mx.ones((16,16),dtype=mx.float32); b=a@a; mx.eval(b); print(b[0,0].item()); print(\"MLX_PREVIOUS_PATH_OK\")"
echo "--- venv import without PYTHONPATH ---"
/private/var/root/Desktop/llm-tools/venv/bin/python -c "import mlx.core as mx; print(mx.__version__, mx.default_device(), mx.metal.is_available()); a=mx.ones((32,32),dtype=mx.float32); b=a@a; mx.eval(b); print(b[0,0].item()); print(\"MLX_VENV_DEFAULT_OK\")"
echo "--- CPU build hashes ---"
python3 -c "import hashlib; [print(hashlib.sha256(open(p,\"rb\").read()).hexdigest(), p) for p in [\"/private/var/root/Desktop/llm-tools/mlxlib_cpu/mlx/core.cpython-313-darwin.so\",\"/private/var/root/Desktop/llm-tools/mlxlib_cpu/mlx/lib/libmlx.dylib\"]]"
' 2>&1
echo host_rc=$?
echo '=== done ==='
