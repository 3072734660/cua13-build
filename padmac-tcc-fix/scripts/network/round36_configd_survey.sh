echo "=== ROUND36 CONFIGD SURVEY ==="
echo "--- host launchctl config/network ---"
sudo -n launchctl list 2>&1 | grep -Ei 'configd|systemconfiguration|network|scpref|pref' | head -60
echo "--- host processes configd ---"
ps -A -o pid,comm 2>/dev/null | grep -Ei 'configd|systemconfiguration' | head -30
echo "--- rootfs plist / binaries ---"
ls -l /var/mnt/rootfs/System/Library/LaunchDaemons/*configd* /var/mnt/rootfs/System/Library/LaunchDaemons/*SystemConfiguration* 2>&1 | head -20
ls -l /var/mnt/rootfs/usr/libexec/configd /var/mnt/rootfs/usr/sbin/configd 2>&1
echo "--- search configd ---"
find /var/mnt/rootfs/System/Library /var/mnt/rootfs/usr/libexec -maxdepth 4 -iname '*configd*' 2>/dev/null | head -30
echo "--- inside chroot processes ---"
sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'ps -A -o pid,comm | grep -Ei "configd|networkd|ipconfig|scutil"; echo ---; ls -l /System/Library/LaunchDaemons/*configd* 2>&1 | head' 2>&1
