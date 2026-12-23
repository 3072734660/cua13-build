echo "=== TEST ARM64 COPUSUBTYPE STRINGIO ==="
DST=/var/mnt/rootfs/usr/local/lib/ruby-arm64
if [ -e "$DST/stringio.bundle" ]; then echo "exists: $DST/stringio.bundle"; exit 1; fi
sudo -n mkdir -p "$DST"
sudo -n cp /var/mobile/round34_stringio_arm64.bundle "$DST/stringio.bundle"
sudo -n chown 0:0 "$DST/stringio.bundle"
sudo -n chmod 755 "$DST/stringio.bundle"
ls -l "$DST/stringio.bundle"
echo "--- sign ---"
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh "$DST" 2>&1 | tail -15
echo "sign_rc=$?"
echo "--- ruby require stringio via -I ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'ruby -I /usr/local/lib/ruby-arm64 -e "require \"stringio\"; s=StringIO.new(\"abc\"); puts s.read; puts :ok"' 2>&1
echo "[ruby require stringio rc=$?]"
echo "--- ruby basic still works ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'ruby --version; echo rc=$?' 2>&1
