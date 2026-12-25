echo "=== round51 finish MLX CPU build/install using patched AR ==="
timeout 900 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
B=/private/var/root/Desktop/llm-tools/mlx-src-0.29.3/build/temp.macosx-10.13-universal2-cpython-313/mlx.core
cmake --build "$B" --target install --config Release --parallel 5 > /private/var/root/Desktop/llm-tools/mlx-cpu-finish.log 2>&1
rc=$?
echo BUILD_INSTALL_RC=$rc >> /private/var/root/Desktop/llm-tools/mlx-cpu-finish.log
echo BUILD_INSTALL_RC=$rc
tail -25 /private/var/root/Desktop/llm-tools/mlx-cpu-finish.log
echo --- installed tree ---
find /private/var/root/Desktop/llm-tools/mlx-src-0.29.3/build/lib.macosx-10.13-universal2-cpython-313/mlx -maxdepth 3 -type f \( -name "core*.so" -o -name "libmlx.dylib" -o -name "_os_warning.py" \) -ls 2>&1 | head -10
' 2>&1
echo host_finish_rc=$?
echo '=== finish script done ==='
