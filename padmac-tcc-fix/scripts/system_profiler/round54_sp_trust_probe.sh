echo "=== round54 system_profiler reporter hashes / trustcache membership ==="
for h in cb04d3611be9edba9a976e1d289b9ae0774e4ace d0cc3f1063d49dc290b5c6e78262238ddc72a513; do echo -n "$h trust_lines="; sudo -n /var/jb/usr/bin/jbctl trustcache info 2>/dev/null | grep -ic "$h"; done
echo '--- reporter executable files count ---'
sudo -n find /var/mnt/rootfs/System/Library/SystemProfiler -path '*/Contents/MacOS/*' -type f 2>/dev/null | wc -l
sudo -n find /var/mnt/rootfs/System/Library/SystemProfiler -path '*/Contents/MacOS/*' -type f 2>/dev/null | head -8
echo '--- sample ldid detail first lines ---'
sudo -n /var/jb/usr/bin/ldid -h /var/mnt/rootfs/System/Library/SystemProfiler/SPApplicationsReporter.spreporter/Contents/MacOS/SPApplicationsReporter 2>&1 | head -14
echo '=== done ==='
