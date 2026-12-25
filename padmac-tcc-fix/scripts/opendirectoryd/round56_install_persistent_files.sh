echo "=== round56 stage identitysvc shim into persistent /opt/local/libexec/macws-od ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
set -e
D=/opt/local/libexec/macws-od
mkdir -p "$D"
cp -p /private/tmp/libod_identitysvc_shim.dylib "$D/libod_identitysvc_shim.dylib"
chmod 755 "$D/libod_identitysvc_shim.dylib"
ls -ld "$D"; ls -l "$D"
' 2>&1
echo host_copy_rc=$?
echo '--- hash of copied shim (same as trusted) ---'
sudo -n /var/jb/usr/bin/ldid -h /var/mnt/rootfs/opt/local/libexec/macws-od/libod_identitysvc_shim.dylib 2>/dev/null | grep 'CDHash=' | head -2
echo '=== done ==='
