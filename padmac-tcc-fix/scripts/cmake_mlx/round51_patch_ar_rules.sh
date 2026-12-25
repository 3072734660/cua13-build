echo '=== patch CMake AR paths ==='
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'python3 /private/tmp/round51_fix_cmake_tools.py; B=/private/var/root/Desktop/llm-tools/mlx-src-0.29.3/build/temp.macosx-10.13-universal2-cpython-313/mlx.core; grep -n llvm-ar "$B/CMakeFiles/rules.ninja" | head -2 | cut -c1-400' 2>&1
echo host_rc=$?
