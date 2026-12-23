echo "=== OPENDIR IMPORTS/STUB 0x80598 ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dyld_info -arch arm64e -imports /usr/libexec/opendirectoryd 2>&1 | head -20' 2>&1 | head -40
echo "--- grep cands ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dyld_info -arch arm64e -imports /usr/libexec/opendirectoryd 2>&1 | grep -Ei "abort|assert|strcmp|CFString|OSByte|0x80598"' 2>&1 | head -40
echo "--- fixups grep 0x80598 ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dyld_info -arch arm64e -fixups /usr/libexec/opendirectoryd 2>&1 | grep -Ei "80598|abort|assert" | head -30' 2>&1 | head -50
