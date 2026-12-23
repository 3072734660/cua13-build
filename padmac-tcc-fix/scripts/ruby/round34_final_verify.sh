echo "=== RUBY FINAL VERIFY ==="
sysctl -n kern.boottime 2>/dev/null || true
ls -l /var/mnt/rootfs/usr/local/bin/ruby /var/mnt/rootfs/usr/local/bin/gem /var/mnt/rootfs/usr/bin/ruby
shasum -a 256 /var/mnt/rootfs/usr/bin/ruby
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'command -v ruby gem; ruby -v; ruby -e "require \"stringio\"; puts StringIO.new(\"xyz\").read; require \"json\"; puts JSON.generate({ok:true})"; echo eval_rc=$?; gem --version; echo gem_rc=$?' 2>&1
echo "[final verify rc=$?]"
