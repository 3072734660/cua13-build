echo "=== round54 add system_profiler reporter CDHashes to trustcache ==="
TMP=/var/mobile/r54_sp_hashes.txt
: > "$TMP"
sudo -n find /var/mnt/rootfs/System/Library/SystemProfiler -path '*/Contents/MacOS/*' -type f 2>/dev/null | while IFS= read -r f; do
  sudo -n /var/jb/usr/bin/ldid -h "$f" 2>/dev/null | sed -n 's/^CDHash=//p' >> "$TMP"
done
sort -u "$TMP" -o "$TMP"
echo "raw_unique_hashes=$(wc -l < "$TMP")"
head -5 "$TMP"
added=0; already=0; fail=0
while IFS= read -r h; do
  out=$(sudo -n /var/jb/usr/bin/jbctl trustcache add "$h" 2>&1); rc=$?
  if [ $rc -eq 0 ]; then added=$((added+1)); else fail=$((fail+1)); echo "FAIL $h rc=$rc $out" | head -2; fi
done < "$TMP"
echo "jbctl_add_success=$added fail=$fail"
echo '--- sample trust check ---'
for h in cb04d3611be9edba9a976e1d289b9ae0774e4ace d0cc3f1063d49dc290b5c6e78262238ddc72a513; do echo -n "$h "; sudo -n /var/jb/usr/bin/jbctl trustcache info 2>/dev/null | grep -ic "$h"; done
echo '=== done ==='
