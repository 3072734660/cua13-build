echo "=== SIGN MACPORTS RUBY TREE ==="
timeout 240 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh /var/mnt/rootfs/opt/local > /var/mobile/round34_sign_ruby.log 2>&1
echo "sign_rc=$?"
wc -l /var/mobile/round34_sign_ruby.log
tail -20 /var/mobile/round34_sign_ruby.log
echo "--- ruby version/eval/stringio ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  '/opt/local/bin/ruby3.3 -e "puts 1+1; require \"stringio\"; puts StringIO.new(\"abc\").read; puts RUBY_PLATFORM"' 2>&1
echo "[ruby eval rc=$?]"
echo "--- gem version ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'command -v gem3.3; gem3.3 --version' 2>&1
echo "[gem rc=$?]"
