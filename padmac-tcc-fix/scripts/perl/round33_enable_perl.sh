echo "=== ENABLE MACPORTS PERL AS DEFAULT ==="
echo "before:"
ls -l /var/mnt/rootfs/usr/local/bin/perl /var/mnt/rootfs/usr/bin/perl 2>&1 || true
if [ -e /var/mnt/rootfs/usr/local/bin/perl ] || [ -L /var/mnt/rootfs/usr/local/bin/perl ]; then
  echo "ERROR: /usr/local/bin/perl already exists; refusing to overwrite"
  exit 1
fi
sudo -n ln -s /opt/local/bin/perl5.34 /var/mnt/rootfs/usr/local/bin/perl
echo "link_rc=$?"
ls -l /var/mnt/rootfs/usr/local/bin/perl
echo "--- default perl ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'command -v perl; perl -v | head -2; perl -e "print 1+1, qq{\n}"; echo; perl -MJSON::PP -e "print JSON::PP->new->canonical->encode({ok=>1}), qq{\n}"' 2>&1
echo "[default perl rc=$?]"
echo "--- check @INC ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'perl -e "print join(qq{\n}, @INC), qq{\n}" | head -8' 2>&1
echo "[inc rc=$?]"
