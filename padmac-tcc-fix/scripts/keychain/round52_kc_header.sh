echo "=== round52 keychain header ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'python3 -c "b=open(\"/Users/root/Library/Keychains/login.keychain-db\",\"rb\").read(160); print(b[:96].hex()); print(repr(b[:160]))"' 2>&1
