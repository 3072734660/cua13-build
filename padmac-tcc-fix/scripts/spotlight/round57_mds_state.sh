echo "=== round57 mds state/crashes after wrapper reload ==="
sudo -n launchctl list 2>&1 | grep -Ei 'mds' | head -20
ps -A -o pid=,etime=,command= | grep -E 'metadata|mds' | grep -v grep | head -20
echo '--- newest mds-related crash reports ---'
sudo -n ls -lt /private/var/mobile/Library/Logs/CrashReporter 2>/dev/null | grep -Ei 'mds|metadata|mdworker' | head -15
