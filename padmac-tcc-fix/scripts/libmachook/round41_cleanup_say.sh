echo "=== CLEANUP STUCK SAY ==="
ps -A -o pid=,ppid=,stat=,etime=,command= 2>/dev/null | grep -E '[/]usr/bin/say |(^| )say -o ' | grep -v grep | head -20 || true
for p in $(ps -A -o pid=,command= 2>/dev/null | awk '/say -o \/private\/tmp\/cua13_r41_say/ && !/awk/ {print $1}'); do
  echo "kill $p"
  sudo -n kill -9 "$p" 2>&1 || true
done
sleep 1
echo "--- after ---"
ps -A -o pid=,stat=,etime=,command= 2>/dev/null | grep -E '[/]usr/bin/say |(^| )say -o ' | grep -v grep | head -20 || true
ls -l /var/mnt/rootfs/private/tmp/cua13_r41_say.aiff 2>&1 || true
