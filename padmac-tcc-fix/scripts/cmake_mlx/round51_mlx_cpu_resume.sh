echo "=== round51 resume MLX CPU build with signed llvm-ar/ranlib ==="
timeout 900 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
set -e
cd /private/var/root/Desktop/llm-tools/mlx-src-0.29.3
B=/private/var/root/Desktop/llm-tools/mlx-src-0.29.3/build/temp.macosx-10.13-universal2-cpython-313/mlx.core
AR=/private/tmp/round51_llvm_ar/llvm-ar
RANLIB=/private/tmp/round51_llvm_ar/llvm-ranlib
cmake -S /private/var/root/Desktop/llm-tools/mlx-src-0.29.3 -B "$B" -DCMAKE_AR="$AR" -DCMAKE_RANLIB="$RANLIB" > /private/var/root/Desktop/llm-tools/mlx-cpu-resume.log 2>&1
echo RECONFIGURE_RC=$? >> /private/var/root/Desktop/llm-tools/mlx-cpu-resume.log
cmake --build "$B" --target install --config Release --parallel 5 >> /private/var/root/Desktop/llm-tools/mlx-cpu-resume.log 2>&1
rc=$?
echo BUILD_INSTALL_RC=$rc >> /private/var/root/Desktop/llm-tools/mlx-cpu-resume.log
echo BUILD_INSTALL_RC=$rc
tail -30 /private/var/root/Desktop/llm-tools/mlx-cpu-resume.log
ls -la /private/var/root/Desktop/llm-tools/mlx-src-0.29.3/build/lib.macosx-10.13-universal2-cpython-313/mlx/ | head -25
' 2>&1
echo host_resume_rc=$?
echo '=== resume script done ==='
