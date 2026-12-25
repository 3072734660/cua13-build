echo "=== round52 check Security.framework csparser bundle ==="
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
S=/System/Library/Frameworks/Security.framework
ls -ld "$S" "$S/PlugIns" "$S/PlugIns/csparser.bundle" 2>&1
ls -la "$S/PlugIns" 2>&1 | head -20
echo --- find csparser below Security.framework ---
find "$S" -maxdepth 5 -iname "*csparser*" -print 2>/dev/null | head -20
echo --- wider find (limited trees) ---
find /System/Library/Frameworks /usr/libexec /usr/lib /Library -maxdepth 6 -iname "csparser.bundle" -print 2>/dev/null | head -20
echo --- csparser references in Security binary ---
strings -a "$S/Security" 2>/dev/null | grep -i csparser | head -10
' 2>&1
echo host_chroot_rc=$?
echo '--- host-side alternative trees / roots ---'
for p in /var/mnt/rootfs/System/Library/Frameworks/Security.framework/PlugIns/csparser.bundle /System/Library/Frameworks/Security.framework/PlugIns/csparser.bundle /private/var/mnt/rootfs/System/Library/Frameworks/Security.framework/PlugIns/csparser.bundle; do echo "[$p]"; sudo -n ls -ld "$p" 2>&1 | head -2; done
echo '=== done ==='
