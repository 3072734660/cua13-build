echo "=== round51 persist signed llvm-ar as default ar/ranlib and test CMake static lib ==="
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
set -e
D=/opt/local/libexec/padmac-llvm-ar
if [ ! -d "$D" ]; then mkdir -p "$D"; cp -a /private/tmp/round51_llvm_ar/llvm-ar "$D/llvm-ar"; ln -s llvm-ar "$D/llvm-ranlib"; fi
for n in ar ranlib; do if [ -e /usr/local/bin/$n ] || [ -L /usr/local/bin/$n ]; then echo EXISTS $n; ls -l /usr/local/bin/$n; else ln -s "$D/llvm-$n" /usr/local/bin/$n; fi; done
ls -l /usr/local/bin/ar /usr/local/bin/ranlib "$D/llvm-ar"
command -v ar ranlib
ar --version 2>&1 | head -2; echo ar_rc=${PIPESTATUS[0]}
ranlib --version 2>&1 | head -2; echo ranlib_rc=${PIPESTATUS[0]}
' 2>&1
echo host_ar_rc=$?
echo '=== done ==='
