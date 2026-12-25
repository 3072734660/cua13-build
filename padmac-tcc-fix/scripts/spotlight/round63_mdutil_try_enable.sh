echo "=== round63 mdutil enable attempt with mds stable + diskarb loaded ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'mdutil -i on / 2>&1 | head -8; echo enable_rc=${PIPESTATUS[0]}' 2>&1 | tail -10
echo '--- mdutil -s / after ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'mdutil -s / 2>&1 | head -6' 2>&1 | tail -8
echo '--- dirs / processes ---'
sudo -n ls -ld /var/mnt/rootfs/.Spotlight-V100 /var/mnt/rootfs/System/Volumes/Data/.Spotlight-V100 2>&1 | head -5
ps -A -o pid=,etime=,command= | grep -E 'diskarbitrationd|Support/mds|mds_stores' | grep -v grep | head -10
echo '=== done ==='
