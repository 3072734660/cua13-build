echo "=== round52 inspect csparser.bundle contents and registration ==="
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
C=/System/Library/Frameworks/Security.framework/Versions/A/PlugIns/csparser.bundle
ls -laR "$C" 2>&1 | head -80
echo --- Info.plist ---
plutil -p "$C/Contents/Info.plist" 2>&1 | head -40
echo --- file ---
find "$C" -type f -exec file {} \; 2>&1 | head -20
echo --- symlinks ---
find "$C" -maxdepth 5 -type l -ls 2>&1 | head -20
echo --- parent PlugIns ---
ls -la /System/Library/Frameworks/Security.framework/Versions/A/PlugIns 2>&1 | head -20
' 2>&1
echo host_chroot_rc=$?
echo '=== done ==='
