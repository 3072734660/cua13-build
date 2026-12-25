echo "=== round66 ls DiskManagement.framework entry ==="
sudo -n ls -ld /var/mnt/rootfs/System/Library/PrivateFrameworks/DiskManagement.framework 2>&1
sudo -n ls -la /var/mnt/rootfs/System/Library/PrivateFrameworks/DiskManagement.framework 2>&1 | head -15
echo '--- chroot view ---'
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'ls -ld /System/Library/PrivateFrameworks/DiskManagement.framework; ls -la /System/Library/PrivateFrameworks/DiskManagement.framework | head -12' 2>&1 | tail -16
