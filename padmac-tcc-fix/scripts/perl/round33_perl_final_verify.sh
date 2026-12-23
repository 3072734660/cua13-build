echo "=== PERL FINAL VERIFY ==="
sysctl -n kern.boottime 2>/dev/null || true
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'command -v perl; perl -e "print qq{path=$^X version=$^V\n}"; perl -MJSON::PP -MDigest::SHA -MPOSIX -e "print qq{modules-ok\n}"; perl -e "use B; print qq{B-ok\n}"' 2>&1
echo "[final verify rc=$?]"
ls -l /var/mnt/rootfs/usr/local/bin/perl
shasum -a 256 /var/mnt/rootfs/usr/bin/perl /var/mnt/rootfs/opt/local/bin/perl5.34 /var/mnt/rootfs/opt/local/lib/perl5/5.34/darwin-thread-multi-2level/CORE/libperl.dylib
