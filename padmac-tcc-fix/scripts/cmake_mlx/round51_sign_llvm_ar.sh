echo "=== round51 sign llvm-ar copy for MLX archive step ==="
sudo -n mkdir -p /var/mnt/rootfs/private/tmp/round51_llvm_ar
sudo -n cp -p /var/mnt/rootfs/usr/local/opt/llvm-18.1.8/bin/llvm-ar /var/mnt/rootfs/private/tmp/round51_llvm_ar/llvm-ar
sudo -n ln -sfn llvm-ar /var/mnt/rootfs/private/tmp/round51_llvm_ar/llvm-ranlib
timeout 120 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh /var/mnt/rootfs/private/tmp/round51_llvm_ar > /var/mobile/round51_sign_llvm_ar.log 2>&1
echo sign_rc=$?
tail -20 /var/mobile/round51_sign_llvm_ar.log
sudo -n /var/jb/usr/bin/ldid -h /var/mnt/rootfs/private/tmp/round51_llvm_ar/llvm-ar 2>/dev/null | grep 'CDHash='
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/tmp/round51_llvm_ar/llvm-ar --version 2>&1 | head -2; echo ar_rc=${PIPESTATUS[0]}; /private/tmp/round51_llvm_ar/llvm-ranlib --version 2>&1 | head -2; echo ranlib_rc=${PIPESTATUS[0]}' 2>&1
echo host_rc=$?
echo '=== done ==='
