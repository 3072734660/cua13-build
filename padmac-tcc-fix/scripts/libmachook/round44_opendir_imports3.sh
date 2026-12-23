echo "=== OPENDIR IMPORT 0x016F ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dyld_info -arch arm64e -imports /usr/libexec/opendirectoryd 2>&1 | grep -E "^0x016[0-9A-Fa-f] "' 2>&1
