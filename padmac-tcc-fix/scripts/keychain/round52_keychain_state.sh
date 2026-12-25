echo "=== round52 keychain auth state ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo --- default-keychain ---; security default-keychain 2>&1
echo --- list-keychains ---; security list-keychains 2>&1
echo --- all keychain paths ---
for p in /Users/root/Library/Keychains /Library/Keychains /System/Library/Keychains /private/var/root/Library/Keychains /root/Library/Keychains; do echo "[$p]"; ls -la "$p" 2>&1 | head -20; done
echo --- default info ---
P=$(security default-keychain 2>/dev/null | tr -d "\"")
echo "P=$P"
security show-keychain-info "$P" 2>&1; echo show_info_rc=$?
security dump-keychain -a "$P" 2>&1 | head -20
echo --- find login.keychain-db anywhere relevant ---
find /Users /Library /private/var/root -maxdepth 6 -name "*keychain*" -ls 2>/dev/null | head -40
' 2>&1
echo host_rc=$?
echo '=== done ==='
