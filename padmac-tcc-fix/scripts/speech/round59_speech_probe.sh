echo "=== round59 speech/audio service probe ==="
sudo -n launchctl list 2>&1 | grep -Ei 'speech|audio|coreaudio|voice|say' | head -30
ps -A -o pid=,etime=,command= | grep -Ei 'speech|audio|coreaudio|voice|synthesis' | grep -v grep | head -20
echo '--- speech dirs ---'
sudo -n ls -l /var/mnt/rootfs/System/Library/Speech 2>&1 | head -20
sudo -n ls -l /var/mnt/rootfs/System/Library/PrivateFrameworks/Speech* 2>&1 | head -20
echo '--- newest speech crashes ---'
sudo -n ls -lt /private/var/mobile/Library/Logs/CrashReporter 2>/dev/null | grep -Ei 'speech|audio|synthesis|say' | head -10
