echo "=== round56 build arm64e __identitysvc interpose shim ==="
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo "DYLD_INSERT_LIBRARIES=[$DYLD_INSERT_LIBRARIES]" | head -2
cd /private/tmp
/usr/local/bin/cc -arch arm64e -dynamiclib -Wno-deprecated-declarations /private/tmp/round56_identitysvc_shim.c -o /private/tmp/libod_identitysvc_shim.dylib 2>/tmp/round56_shim_cc.log
echo compile_rc=$?
tail -12 /tmp/round56_shim_cc.log
ls -l /private/tmp/libod_identitysvc_shim.dylib 2>&1
file /private/tmp/libod_identitysvc_shim.dylib 2>&1 | head -2
codesign --force --sign - /private/tmp/libod_identitysvc_shim.dylib 2>&1 | head -4; echo codesign_rc=$?
' 2>&1
echo host_rc=$?
echo '--- ldid hash host ---'
sudo -n /var/jb/usr/bin/ldid -h '/var/mnt/rootfs/private/tmp/libod_identitysvc_shim.dylib' 2>&1 | grep -E 'CDHash=|Executable=' | head -5
echo '=== done ==='
