echo "=== round56 shim test log size / leftovers ==="
sudo -n ls -lh /var/mnt/rootfs/private/tmp/r56_od_shim.log /var/mnt/rootfs/private/tmp/r55_od_after.log 2>&1
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
