echo "=== round60 AudioComponentRegistrar binary info ==="
sudo -n file /var/mnt/rootfs/System/Library/Frameworks/AudioToolbox.framework/AudioComponentRegistrar 2>&1 | cut -c1-500
sudo -n ls -l /var/mnt/rootfs/System/Library/Frameworks/AudioToolbox.framework/AudioComponentRegistrar 2>&1
sudo -n /var/jb/usr/bin/ldid -h /var/mnt/rootfs/System/Library/Frameworks/AudioToolbox.framework/AudioComponentRegistrar 2>/dev/null | grep '^CDHash=' | head -4
sudo -n /var/jb/usr/bin/ldid -h /var/mnt/rootfs/System/Library/Frameworks/AudioToolbox.framework/AudioComponentRegistrar 2>/dev/null | head -12
