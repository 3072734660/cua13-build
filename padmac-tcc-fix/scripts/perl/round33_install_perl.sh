echo "=== INSTALL MACPORTS PERL 5.34 INTO /opt/local ==="
PKG=/var/mobile/perl5.34-5.34.3_1.darwin_22.arm64.tbz2
echo "before:"
ls -ld /opt /opt/local 2>&1 || true
ls -l "$PKG"
shasum -a 256 "$PKG"
command -v tar
echo "--- extract ---"
sudo -n tar -xpf "$PKG" -C /var/mnt/rootfs 2>&1
echo "tar_rc=$?"
ls -l /var/mnt/rootfs/opt/local/bin/perl5.34 /var/mnt/rootfs/opt/local/lib/perl5/5.34/darwin-thread-multi-2level/CORE/libperl.dylib 2>&1
echo "--- run version ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/opt/local/bin/perl5.34 -v' 2>&1
echo "[perl -v rc=$?]"
echo "--- run simple eval ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/opt/local/bin/perl5.34 -e "print 1+1, qq{\\n}"' 2>&1
echo "[perl eval rc=$?]"
