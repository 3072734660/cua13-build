echo "=== round70 remove empty Spotlight dir (revert) ==="
sudo -n rmdir /var/mnt/rootfs/.Spotlight-V100 2>&1; echo rmdir_rc=$?
sudo -n ls -ld /var/mnt/rootfs/.Spotlight-V100 2>&1 | head -2
sudo -n launchctl list 2>&1 | grep -Ei 'mds|diskar|opendirectory' | head -10
