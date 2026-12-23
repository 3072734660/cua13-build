echo "=== INSTALL MACPORTS RUBY 3.3 INTO /opt/local ==="
PKG=/var/mobile/ruby33-3.3.14_0+yjit.darwin_22.arm64.tbz2
echo "before:"
ls -ld /opt/local/bin/ruby3.3 2>&1 || true
ls -l "$PKG"
shasum -a 256 "$PKG"
tar -tf "$PKG" > /var/mobile/round34_ruby_tar_list.txt
wc -l /var/mobile/round34_ruby_tar_list.txt
: > /var/mobile/round34_ruby_conflicts.txt
while IFS= read -r p; do
  p=${p#./}
  [ -z "$p" ] && continue
  q="/var/mnt/rootfs/$p"
  if [ -e "$q" ] || [ -L "$q" ]; then
    if [ ! -d "$q" ]; then echo "$p" >> /var/mobile/round34_ruby_conflicts.txt; fi
  fi
done < /var/mobile/round34_ruby_tar_list.txt
echo "conflicts:"
wc -l /var/mobile/round34_ruby_conflicts.txt
head -20 /var/mobile/round34_ruby_conflicts.txt
grep -v -E '^\+(PORTFILE|CONTENTS|DESC|STATE|COMMENT)$' /var/mobile/round34_ruby_conflicts.txt > /var/mobile/round34_ruby_real_conflicts.txt
if [ -s /var/mobile/round34_ruby_real_conflicts.txt ]; then echo "REAL CONFLICTS; aborting before extract"; exit 1; fi
echo "only MacPorts metadata collisions; extracting ./opt only"
echo "--- extract ---"
sudo -n tar -xpf "$PKG" -C /var/mnt/rootfs ./opt 2> /var/mobile/round34_ruby_extract.err
echo "tar_rc=$?"
wc -l /var/mobile/round34_ruby_extract.err
tail -3 /var/mobile/round34_ruby_extract.err
ls -l /var/mnt/rootfs/opt/local/bin/ruby3.3 /var/mnt/rootfs/opt/local/lib/libruby.3.3.dylib 2>&1
echo "--- version ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/opt/local/bin/ruby3.3 --version' 2>&1
echo "[ruby version rc=$?]"
echo "--- eval/stringio ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/opt/local/bin/ruby3.3 -e "puts 1+1; require \"stringio\"; puts StringIO.new(\"abc\").read"' 2>&1
echo "[ruby eval rc=$?]"
