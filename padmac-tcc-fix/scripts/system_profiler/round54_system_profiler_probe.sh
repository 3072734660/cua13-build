echo "=== round54 system_profiler baseline + reporter architecture/signature probe ==="
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo --- main arch ---; file /usr/sbin/system_profiler 2>&1 | head -4; ls -l /usr/sbin/system_profiler
echo --- listDataTypes ---
system_profiler -listDataTypes >/private/tmp/sp54_out.txt 2>/private/tmp/sp54_err.txt; rc=$?; echo rc=$rc
wc -c /private/tmp/sp54_out.txt /private/tmp/sp54_err.txt
head -8 /private/tmp/sp54_out.txt; head -10 /private/tmp/sp54_err.txt
echo --- reporter count and sample ---
find /System/Library/SystemProfiler -maxdepth 1 -name "*.spreporter" -type d 2>/dev/null | wc -l
ls /System/Library/SystemProfiler 2>/dev/null | head -15
F=/System/Library/SystemProfiler/SPApplicationsReporter.spreporter/Contents/MacOS/SPApplicationsReporter
ls -l "$F" 2>&1
file "$F" 2>&1 | head -3
echo --- reporter codesign (sample) ---
codesign -dv "$F" 2>&1 | head -9
' 2>&1
echo host_rc=$?
echo '--- sample reporter hashes/trust ---'
F=/var/mnt/rootfs/System/Library/SystemProfiler/SPApplicationsReporter.spreporter/Contents/MacOS/SPApplicationsReporter
sudo -n /var/jb/usr/bin/ldid -h "$F" 2>&1 | grep -E 'CDHash=|Executable=' | head -6
echo '=== done ==='
