echo "=== RUBY OPTIONAL FINAL VERIFY ==="
sysctl -n kern.boottime 2>/dev/null || true
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'ruby -v; ruby -e "require \"openssl\"; require \"zlib\"; require \"psych\"; require \"fiddle\"; puts :all_ok; puts OpenSSL::OPENSSL_VERSION; puts Zlib::VERSION; puts Psych::VERSION; puts Fiddle::VERSION"' 2>&1
echo "[final verify rc=$?]"
