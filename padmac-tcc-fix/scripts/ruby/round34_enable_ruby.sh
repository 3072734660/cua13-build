echo "=== ENABLE MACPORTS RUBY AS DEFAULT ==="
echo "before:"
ls -l /var/mnt/rootfs/usr/local/bin/ruby /var/mnt/rootfs/usr/local/bin/gem /var/mnt/rootfs/usr/local/bin/bundle /var/mnt/rootfs/usr/local/bin/erb /var/mnt/rootfs/usr/local/bin/irb 2>&1 || true
for n in ruby gem bundle erb irb; do
  if [ -e "/var/mnt/rootfs/usr/local/bin/$n" ] || [ -L "/var/mnt/rootfs/usr/local/bin/$n" ]; then echo "ERROR: $n exists"; exit 1; fi
done
sudo -n ln -s /opt/local/bin/ruby3.3 /var/mnt/rootfs/usr/local/bin/ruby
sudo -n ln -s /opt/local/bin/gem3.3 /var/mnt/rootfs/usr/local/bin/gem
sudo -n ln -s /opt/local/bin/bundle3.3 /var/mnt/rootfs/usr/local/bin/bundle
sudo -n ln -s /opt/local/bin/erb3.3 /var/mnt/rootfs/usr/local/bin/erb
sudo -n ln -s /opt/local/bin/irb3.3 /var/mnt/rootfs/usr/local/bin/irb
ls -l /var/mnt/rootfs/usr/local/bin/ruby /var/mnt/rootfs/usr/local/bin/gem
echo "--- default ruby ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'command -v ruby gem bundle erb irb; ruby -v; ruby -e "require \"stringio\"; puts StringIO.new(\"xyz\").read; require \"json\"; puts JSON.generate({ok:true})"; echo ruby_eval_rc=$?; gem --version; echo gem_rc=$?' 2>&1
echo "[default ruby rc=$?]"
echo "--- optional openssl require (expected missing libs) ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'ruby -e "require \"openssl\"; puts OpenSSL::OPENSSL_VERSION" 2>&1 | tail -3' 2>&1
echo "[openssl rc=$?]"
