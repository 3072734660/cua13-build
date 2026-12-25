echo "=== round55 inspect and trust OpenDirectory module bundles ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
find /System/Library/OpenDirectory/Modules -type f -path "*/Contents/MacOS/*" 2>/dev/null | head -30
echo count=$(find /System/Library/OpenDirectory/Modules -type f -path "*/Contents/MacOS/*" 2>/dev/null | wc -l)
' 2>&1 | head -40
TMP=/var/mobile/r55_od_hashes.txt
: > "$TMP"
sudo -n find /var/mnt/rootfs/System/Library/OpenDirectory/Modules -type f 2>/dev/null | while IFS= read -r f; do
  sudo -n /var/jb/usr/bin/ldid -h "$f" 2>/dev/null | sed -n 's/^CDHash=//p' >> "$TMP"
done
sort -u "$TMP" -o "$TMP"
echo "od_raw_unique_hashes=$(wc -l < "$TMP")"; head -6 "$TMP"
added=0; fail=0
while IFS= read -r h; do
  out=$(sudo -n /var/jb/usr/bin/jbctl trustcache add "$h" 2>&1); rc=$?
  if [ $rc -eq 0 ]; then added=$((added+1)); else fail=$((fail+1)); [[ $fail -le 3 ]] && echo "FAIL $h rc=$rc $out" | head -1; fi
done < "$TMP"
echo "jbctl_add_success=$added fail=$fail"
echo '=== done ==='
