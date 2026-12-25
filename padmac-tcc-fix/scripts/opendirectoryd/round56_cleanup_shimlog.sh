echo "=== round56 remove huge retry test log ==="
sudo -n rm -f /var/mnt/rootfs/private/tmp/r56_od_shim.log
sudo -n ls -l /var/mnt/rootfs/private/tmp/r56_od_shim.log 2>&1 | head -2
ps -A -o pid=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -3
