echo "=== round63 final: diskarb + mds + mds_stores running, mdutil still unknown ==="
sudo -n launchctl list 2>&1 | grep -Ei 'diskarbitration|mds|opendirectory' | head -15
ps -A -o pid=,etime=,%cpu=,command= | grep -E 'diskarbitrationd|Support/mds|mds_stores|/usr/libexec/opendirectoryd' | grep -v grep | head -10
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'mdutil -s / 2>&1 | head -4; dscl . -list /Users | wc -l' 2>&1 | tail -5
sudo -n wc -l -c /var/jb/var/mobile/macos-mds.err 2>&1 | head -2
uptime
ps -p 84802 -o pid=,comm= | head -2
echo '=== done ==='
