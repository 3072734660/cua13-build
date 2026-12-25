echo "=== round51 CMake AR debug ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
B=/private/var/root/Desktop/llm-tools/mlx-src-0.29.3/build/temp.macosx-10.13-universal2-cpython-313/mlx.core
echo --- cache ---; grep -n "CMAKE_AR\|CMAKE_RANLIB\|CMAKE_LIBTOOL" "$B/CMakeCache.txt" | head -25
echo --- compiler cmake AR ---; grep -n "AR\|RANLIB" "$B/CMakeFiles/3.31.6/CMakeCXXCompiler.cmake" | head -20
echo --- build.ninja rule ---; grep -n "libnanobind-static.a:" "$B/build.ninja" | head -2 | cut -c1-500
echo --- build.ninja AR var ---; grep -n "CMAKE_AR\|RULE_LAUNCH_LINK\|AR=" "$B/build.ninja" | head -12 | cut -c1-500
echo --- rules.ninja ar ---; grep -n -E "command = .*ar |COMMAND.*ar " "$B/CMakeFiles/rules.ninja" | head -8 | cut -c1-500
' 2>&1
echo host_rc=$?
echo '=== done ==='
