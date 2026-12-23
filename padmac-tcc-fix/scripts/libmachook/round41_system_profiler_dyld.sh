echo "=== SYSTEM_PROFILER DYLD/REPORTER PROBE ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'DYLD_PRINT_LIBRARIES=1 system_profiler -listDataTypes > /private/tmp/r41_sp.out 2> /private/tmp/r41_sp.err; echo sp_rc=$?; wc -c /private/tmp/r41_sp.out /private/tmp/r41_sp.err; cat /private/tmp/r41_sp.out; echo ---ERR-GREP---; grep -Ei "spreporter|systemprofiler|error|fail|denied|not" /private/tmp/r41_sp.err | head -20; echo ---ERRLINES---; wc -l /private/tmp/r41_sp.err' 2>&1 | head -80
echo "--- reporter sample ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'ls -ld /System/Library/SystemProfiler/SPSoftwareDataType.spreporter 2>&1; ls -l /System/Library/SystemProfiler/SPSoftwareDataType.spreporter/Contents 2>&1 | head; head -20 /System/Library/SystemProfiler/SPSoftwareDataType.spreporter/Contents/Info.plist 2>&1' 2>&1 | head -40
