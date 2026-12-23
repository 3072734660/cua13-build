echo "=== LIST MACPORTS RUBY COMMANDS ==="
ls -l /var/mnt/rootfs/opt/local/bin | grep -Ei 'ruby|gem|bundle|erb|irb' | head -40
echo "--- which with current PATH ---"
sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'command -v ruby gem gem3.3 bundle irb; ls -l /opt/local/bin | grep -Ei "ruby|gem|bundle|erb|irb" | head -30' 2>&1
