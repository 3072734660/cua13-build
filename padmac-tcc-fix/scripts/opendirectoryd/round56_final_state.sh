echo "=== round56 final stable state: OpenDirectory shim wrapper ==="
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -5
ps -A -o pid=,ppid=,etime=,stat=,command= | grep -E '/usr/libexec/opendirectoryd|/usr/bin/dscl' | grep -v grep | head -5
echo '--- wrapper files ---'
sudo -n ls -l /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-opendirectoryd.plist /var/mnt/rootfs/opt/local/libexec/macws-od/libod_identitysvc_shim.dylib /var/mnt/rootfs/opt/local/libexec/macws-od/od_shim_launcher.sh 2>&1
echo '--- latest od crashes (should be pre-wrapper) ---'
sudo -n ls -lt /private/var/mobile/Library/Logs/CrashReporter/opendirectoryd-*.ips 2>/dev/null | head -4
echo '--- wrapper err log size and content head ---'
sudo -n wc -l -c /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err 2>&1
sudo -n head -8 /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err 2>&1 | cut -c1-250
echo '--- trustcache items ---'
for h in 8b31d7ee710fe2fad6c906fbae45c0e394165423 06b9d5e16f79bf63916e7151dfbbc059025643f3; do echo -n "$h "; sudo -n /var/jb/usr/bin/jbctl trustcache info 2>/dev/null | grep -ic "$h"; done
echo '--- system stability ---'
uptime
ps -p 84802 -o pid=,comm= | head -2
ps -p 6640 -o pid=,comm= | head -2
echo '=== done ==='
