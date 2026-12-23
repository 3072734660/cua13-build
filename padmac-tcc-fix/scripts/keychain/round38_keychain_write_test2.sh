echo "=== KEYCHAIN WRITE TEST 2 (real rc) ==="
echo -n "start: "; date +%s
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'security add-generic-password -s cua13.r24.test2 -a cua13-r24 -w r24-temp-password2; echo ADD_RC=$?' 2>&1
echo "[add outer rc=$?]"
echo -n "after add: "; date +%s
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'security find-generic-password -s cua13.r24.test2 -a cua13-r24; echo FIND_RC=$?' 2>&1 | tail -20
echo "[find outer rc=$?]"
echo "--- dump-keychain grep test ---"
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'security dump-keychain 2>&1 | grep -i cua13 | head -5; echo DUMP_RC=$?' 2>&1 | tail -10
echo "--- keychain file mtimes ---"
ls -lt /var/mnt/rootfs/Users/root/Library/Keychains 2>&1 | head -10
ls -lt /var/mnt/rootfs/private/var/root/Library/Keychains 2>&1 | head -10
echo -n "end: "; date +%s
