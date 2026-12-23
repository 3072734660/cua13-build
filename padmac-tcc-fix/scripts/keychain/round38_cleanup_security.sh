echo "=== CLEANUP STUCK SECURITY ==="
echo "--- before ---"
ps -A -o pid=,ppid=,stat=,etime=,command= 2>/dev/null | grep -E 'security (add|find|delete)-generic-password|security dump-keychain' | grep -v grep || true
for p in $(ps -A -o pid=,command= 2>/dev/null | awk '/security (add|find|delete)-generic-password|security dump-keychain/ && !/awk/ {print $1}'); do
  echo "kill $p"
  sudo -n kill -9 "$p" 2>&1 || true
done
sleep 1
echo "--- after ---"
ps -A -o pid=,ppid=,stat=,etime=,command= 2>/dev/null | grep -E 'security (add|find|delete)-generic-password|security dump-keychain' | grep -v grep || true
echo "--- securityd launchctl ---"
sudo -n launchctl list 2>&1 | grep -Ei 'securityd' | head -10
