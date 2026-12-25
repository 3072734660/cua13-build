echo "=== round56 place persistent launcher and verify uploaded v4 plist ==="
sudo -n cp /var/mnt/rootfs/private/tmp/round56_od_shim_launcher_final.sh /var/mnt/rootfs/opt/local/libexec/macws-od/od_shim_launcher.sh
sudo -n chmod 755 /var/mnt/rootfs/opt/local/libexec/macws-od/od_shim_launcher.sh
sudo -n ls -l /var/mnt/rootfs/opt/local/libexec/macws-od/ /var/mobile/round56_od_wrapper_v4.plist 2>&1
sudo -n head -5 /var/mnt/rootfs/opt/local/libexec/macws-od/od_shim_launcher.sh
