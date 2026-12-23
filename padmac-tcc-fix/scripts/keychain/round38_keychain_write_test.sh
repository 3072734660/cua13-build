echo "=== KEYCHAIN WRITE TEST ==="
SERVICE=cua13.r24.test
ACCOUNT=cua13-r24
PASSWORD=r24-temp-password
echo "--- before find (expect fail) ---"
timeout 15 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c "security find-generic-password -s '$SERVICE' -a '$ACCOUNT' -w" 2>&1 | tail -4
echo "[before rc=$?]"
echo "--- add-generic-password ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c "security add-generic-password -s '$SERVICE' -a '$ACCOUNT' -w '$PASSWORD'" 2>&1 | tail -8
echo "[add rc=$?]"
echo "--- find ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c "security find-generic-password -s '$SERVICE' -a '$ACCOUNT' -w" 2>&1 | tail -8
echo "[find rc=$?]"
echo "--- delete ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c "security delete-generic-password -s '$SERVICE' -a '$ACCOUNT'" 2>&1 | tail -8
echo "[delete rc=$?]"
