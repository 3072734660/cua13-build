echo "=== round51 find working ar/ranlib and inspect MLX partial build ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
for x in ar ranlib libtool; do printf "%s: " "$x"; which -a "$x" 2>/dev/null | tr "\n" " "; echo; done
for p in /usr/bin/ar /Library/Developer/CommandLineTools/usr/bin/ar /usr/local/opt/llvm-18.1.8/bin/llvm-ar /usr/local/opt/llvm-18.1.8/bin/llvm-ranlib /Library/Developer/CommandLineTools/usr/bin/ranlib; do echo "--- $p"; ls -l "$p" 2>&1 | cut -c1-150; "$p" --version 2>&1 | head -2; echo "rc=${PIPESTATUS[0]}"; done
echo --- MLX build state ---
B=/private/var/root/Desktop/llm-tools/mlx-src-0.29.3/build/temp.macosx-10.13-universal2-cpython-313/mlx.core
ls -l "$B/libmlx.dylib" "$B/CMakeCache.txt" 2>&1 | cut -c1-200
grep -E "^(CMAKE_AR|CMAKE_RANLIB|CMAKE_INSTALL_PREFIX|MLX_PYTHON_BINDINGS_OUTPUT_DIRECTORY):" "$B/CMakeCache.txt" 2>/dev/null | head -10
' 2>&1
echo host_rc=$?
echo '=== done ==='
