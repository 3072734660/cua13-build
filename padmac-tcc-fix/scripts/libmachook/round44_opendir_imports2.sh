echo "=== OPENDIR GOT 0x800b78 ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dyld_info -arch arm64e -fixups /usr/libexec/opendirectoryd 2>&1 | grep -Ei "800b78" | head -20' 2>&1
echo "--- nearby got entries ---"
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dyld_info -arch arm64e -fixups /usr/libexec/opendirectoryd 2>&1 | grep -E "800b[0-9a-f]{2}" | head -30' 2>&1 | head -50
