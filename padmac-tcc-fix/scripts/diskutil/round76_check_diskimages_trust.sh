echo "=== round76 check diskimagesiod CDHash in trustcache ==="
sudo -n /var/jb/usr/bin/ldid -h /var/mnt/rootfs/usr/libexec/diskimagesiod 2>/dev/null | grep '^CDHash=' | head -5
echo '--- trustcache hits ---'
for h in 635d79008c103e238df56e482c8c40ef7d267dc6; do echo -n "$h "; sudo -n /var/jb/usr/bin/jbctl trustcache info 2>/dev/null | grep -ic "$h"; done
echo '--- current system diskimages jobs state ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -10
