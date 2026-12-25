echo "=== round59 macOS speech synthesizer files under chroot ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo --- Speech tree ---
find /System/Library/Speech -maxdepth 4 -print 2>/dev/null | head -60
echo --- PrivateFramework candidates ---
ls -d /System/Library/PrivateFrameworks/*Speech* /System/Library/PrivateFrameworks/TextToSpeech* 2>/dev/null | head -30
echo --- say binary linked libs ---
otool -L /usr/bin/say 2>/dev/null | head -20
' 2>&1
echo host_rc=$?
