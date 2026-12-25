echo "=== round59 MacinTalk bundle files and CDHashes ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
find /System/Library/Speech/Synthesizers -type f -print 2>/dev/null | head -30
echo --- hashes ---
find /System/Library/Speech/Synthesizers -type f 2>/dev/null | while IFS= read -r f; do h=$(ldid -h "$f" 2>/dev/null | sed -n "s/^CDHash=//p"); [ -n "$h" ] && echo "$h  $f"; done | sort -u | head -30
' 2>&1
echo host_rc=$?
