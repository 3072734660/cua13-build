echo "=== round72 retest System Events process query after dscl/DA/mds fixes ==="
timeout 35 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
SE="/System/Library/CoreServices/System Events.app/Contents/MacOS/System Events"
"$SE" >/private/tmp/r72_se.out 2>/private/tmp/r72_se.err &
SEPID=$!
echo sep=$SEPID
trap "kill $SEPID 2>/dev/null" EXIT
sleep 2
if kill -0 $SEPID 2>/dev/null; then echo SE_ALIVE=yes; else echo SE_ALIVE=no; fi
for sc in "tell application \"System Events\" to get name" "tell application \"System Events\" to get version" "tell application \"System Events\" to count processes" "tell application \"System Events\" to exists process \"Finder\"" "tell application \"System Events\" to get name of every process"; do
  echo "--- $sc"
  /usr/bin/osascript -e "$sc" 2>&1 | head -3
  echo osascript_rc=${PIPESTATUS[0]}
done
kill $SEPID 2>/dev/null
sleep 1
echo '--- after kill ---'
ps -p $SEPID -o pid=,command= | head -2
' 2>&1
echo host_rc=$?
ps -A -o pid=,etime=,command= | grep -E 'System Events.app/Contents/MacOS/System Events' | grep -v grep | head -5
echo '=== done ==='
