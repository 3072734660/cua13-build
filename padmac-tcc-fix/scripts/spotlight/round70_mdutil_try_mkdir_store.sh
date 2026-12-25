echo "=== round70 try empty /.Spotlight-V100 with mds running then mdutil enable ==="
sudo -n ls -ld /var/mnt/rootfs/.Spotlight-V100 2>&1 | head -3
echo '--- create empty index dir ---'
sudo -n mkdir -p /var/mnt/rootfs/.Spotlight-V100
sudo -n chown root:wheel /var/mnt/rootfs/.Spotlight-V100
sudo -n chmod 700 /var/mnt/rootfs/.Spotlight-V100
sudo -n ls -ld /var/mnt/rootfs/.Spotlight-V100
echo '--- mdutil -s / and -i on / ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'mdutil -s / 2>&1 | head -5; mdutil -i on / 2>&1 | head -8; echo en_rc=${PIPESTATUS[0]}; mdutil -s / 2>&1 | head -5' 2>&1 | tail -14
echo '--- dir contents/state after ---'
sudo -n ls -la /var/mnt/rootfs/.Spotlight-V100 2>&1 | head -15
sudo -n launchctl list 2>&1 | grep -Ei 'diskar|mds|opendirectory' | head -15
ps -A -o pid=,etime=,%cpu=,command= | grep -E 'diskarbitrationd|Support/mds|mds_stores|/usr/libexec/opendirectoryd' | grep -v grep | head -10
echo '=== done ==='
