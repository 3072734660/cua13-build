echo "=== latest opendirectoryd .ips ==="
sudo -n ls -lt /private/var/mobile/Library/Logs/CrashReporter/opendirectoryd-*.ips 2>/dev/null | head -8
