echo "=== round51 build MLX 0.29.3 CPU-only via CMake ==="
timeout 3600 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
cd /private/var/root/Desktop/llm-tools
rm -rf mlxlib_cpu mlx-cpu-build.log
rm -rf /private/var/root/Desktop/llm-tools/mlx-src-0.29.3/build
export PYPI_RELEASE=1
export CMAKE_GENERATOR=Ninja
export CMAKE_BUILD_PARALLEL_LEVEL=5
export CMAKE_ARGS="-DMLX_BUILD_METAL=OFF -DMLX_BUILD_GGUF=OFF -DFETCHCONTENT_SOURCE_DIR_JSON=/private/var/root/Desktop/llm-tools/mlx-deps/json -DFETCHCONTENT_SOURCE_DIR_FMT=/private/var/root/Desktop/llm-tools/mlx-deps/fmt -DPython_EXECUTABLE=/private/var/root/Desktop/llm-tools/venv/bin/python -DCMAKE_BUILD_TYPE=Release"
date
venv/bin/pip install --no-build-isolation --no-deps --target /private/var/root/Desktop/llm-tools/mlxlib_cpu /private/var/root/Desktop/llm-tools/mlx-src-0.29.3 > /private/var/root/Desktop/llm-tools/mlx-cpu-build.log 2>&1
rc=$?
date
echo PIP_BUILD_RC=$rc
tail -40 /private/var/root/Desktop/llm-tools/mlx-cpu-build.log
if [ $rc -eq 0 ]; then ls -la /private/var/root/Desktop/llm-tools/mlxlib_cpu/mlx/core*.so /private/var/root/Desktop/llm-tools/mlxlib_cpu/mlx/lib/libmlx.dylib 2>&1; fi
' 2>&1
echo host_build_rc=$?
echo '=== build script done ==='
