echo "=== OPENDIR LOGSHOW ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c "which log; timeout 25 log show --last 20m --style compact 2>/dev/null | grep -i opendirectoryd | tail -80" 2>&1 | head -120
