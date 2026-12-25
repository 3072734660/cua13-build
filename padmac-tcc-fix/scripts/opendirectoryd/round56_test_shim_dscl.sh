echo "=== round56 opendirectoryd with blocking shim, then dscl client ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
DYLD_INSERT_LIBRARIES=/private/tmp/libod_identitysvc_shim.dylib:$DYLD_INSERT_LIBRARIES OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug /usr/libexec/opendirectoryd >/private/tmp/r56_od_with_dscl.log 2>&1 &
ODPID=$!
echo odpid=$ODPID
sleep 2
if kill -0 $ODPID 2>/dev/null; then echo OD_ALIVE=yes; else echo OD_ALIVE=no; fi
echo --- dscl client ---
/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round56_dscl_client.py 2>&1
echo client_done
echo --- od tail after client ---
if kill -0 $ODPID 2>/dev/null; then echo OD_STILL_ALIVE=yes; else echo OD_STILL_ALIVE=no; fi
tail -25 /private/tmp/r56_od_with_dscl.log 2>/dev/null | cut -c1-450
echo --- log size ---; wc -c /private/tmp/r56_od_with_dscl.log 2>/dev/null
kill $ODPID 2>/dev/null; sleep 1; kill -9 $ODPID 2>/dev/null
echo CHILD_STOPPED
' 2>&1
echo outer_rc=$?
echo '--- leftover od/dscl ---'; ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd|/usr/bin/dscl' | grep -v grep | head -5
echo '=== done ==='
