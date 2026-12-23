echo "=== SIGN MACPORTS PERL TREE ==="
ls -l /var/jb/usr/macOS/bin/sign_installed.sh
echo "--- sign (log) ---"
timeout 240 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh /var/mnt/rootfs/opt/local > /var/mobile/round33_sign_perl.log 2>&1
echo "sign_rc=$?"
wc -l /var/mobile/round33_sign_perl.log
tail -30 /var/mobile/round33_sign_perl.log
echo "--- verify default perl modules ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'perl -MJSON::PP -e "print JSON::PP->new->canonical->encode({ok=>1}), qq{\n}"; echo json_rc=$?; perl -e "use B; print qq{B ok\n}"; echo b_rc=$?' 2>&1
echo "[verify rc=$?]"
