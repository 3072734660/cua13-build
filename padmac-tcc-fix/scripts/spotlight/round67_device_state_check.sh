echo "=== round67 emergency state check uptime/SpringBoard/launchd ==="
uptime
ps -p 84802 -o pid=,etime=,comm= | head -2
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd|/usr/libexec/securityd|/usr/libexec/diskarbitrationd|Support/mds|mds_stores' | grep -v grep | head -15
sudo -n launchctl list 2>&1 | grep -Ei 'macwsguide|diskarbitration|diskmanagement|mds|opendirectory' | head -20
echo '--- trustcache / persistent files still there? ---'
sudo -n ls -l /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-opendirectoryd.plist /var/mnt/rootfs/opt/local/libexec/macws-od/libod_identitysvc_shim.dylib 2>&1 | head -5
ps -p 6640 -o pid=,etime=,comm= | head -2
echo '=== done ==='
