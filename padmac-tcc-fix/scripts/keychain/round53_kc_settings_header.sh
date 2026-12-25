echo "=== round53 SecKeychainSettings header ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'H=/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk/System/Library/Frameworks/Security.framework/Headers/SecKeychain.h; grep -n -A28 -B8 "SecKeychainSettings" "$H" | head -90' 2>&1
