echo "=== round60 find macOS AudioComponentRegistrar XPC service ==="
sudo -n find /var/mnt/rootfs/System/Library /var/mnt/rootfs/usr/libexec /var/mnt/rootfs/Library -iname '*AudioComponentRegistrar*' -print 2>/dev/null | head -20
echo '--- process/launchctl names ---'
sudo -n launchctl list 2>&1 | grep -Ei 'AudioComponent|audio.*Regist|coreaudio|AudioToolbox' | head -20
ps -A -o pid=,etime=,command= | grep -Ei 'AudioComponent|coreaudio|AudioToolbox' | grep -v grep | head -20
echo '--- likely XPC dirs ---'
sudo -n ls -l /var/mnt/rootfs/System/Library/Frameworks/AudioToolbox.framework/XPCServices 2>&1 | head -20
sudo -n ls -l /var/mnt/rootfs/System/Library/PrivateFrameworks/AudioToolboxCore.framework/XPCServices 2>&1 | head -20
