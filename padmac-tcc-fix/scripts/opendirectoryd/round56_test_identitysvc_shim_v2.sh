echo "=== round56 trust + test __identitysvc interpose shim with opendirectoryd ==="
sudo -n /var/jb/usr/bin/jbctl trustcache add 8b31d7ee710fe2fad6c906fbae45c0e394165423 2>&1; echo trust_rc=$?
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
export DYLD_INSERT_LIBRARIES=/private/tmp/libod_identitysvc_shim.dylib:$DYLD_INSERT_LIBRARIES
OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug /usr/libexec/opendirectoryd >/private/tmp/r56_od_shim_v2.log 2>&1 &
ODPID=$!
echo odpid=$ODPID
sleep 3
if kill -0 $ODPID 2>/dev/null; then echo ALIVE_AFTER_3S=yes; else echo ALIVE_AFTER_3S=no; fi
echo --- shim / identity lines ---
grep -E "padmac-shim|identity|Identity|kauth|abort|Invalid|fail|Fatal" /private/tmp/r56_od_shim_v2.log 2>/dev/null | tail -25 | cut -c1-400
echo --- tail ---; tail -12 /private/tmp/r56_od_shim_v2.log 2>/dev/null | cut -c1-400
kill $ODPID 2>/dev/null; sleep 1; kill -9 $ODPID 2>/dev/null
echo CHILD_STOPPED
' 2>&1
echo outer_rc=$?
echo '--- leftovers ---'; ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
echo '--- newest od crashes ---'; ls -t /private/var/mobile/Library/Logs/CrashReporter/opendirectoryd-*.ips 2>/dev/null | head -3
echo '=== done ==='

