echo "=== round58 list disk* wrapper plists ==="
sudo -n ls -l /var/jb/usr/macOS/LaunchDaemons/ 2>&1 | grep -Ei 'disk|arbitration' | head -20
ps -A -o pid=,etime=,command= | grep -Ei 'diskarbitration|diskmanagementd' | grep -v grep | head -10
