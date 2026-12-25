echo "=== inspect SecRequirement header and symbols ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
H=/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk/System/Library/Frameworks/Security.framework/Headers
ls "$H"/SecRequirement.h "$H"/SecCode.h 2>&1 | head
grep -n -A6 -B2 "SecRequirementCreateWithString" "$H"/SecRequirement.h 2>/dev/null | head -50
echo --- exported symbols ---
nm -gU /System/Library/Frameworks/Security.framework/Security 2>/dev/null | grep -E "SecRequirementCreateWithString|SecRequirementCreateWithStringAndErrors" | head -10
' 2>&1
echo host_rc=$?
echo '=== done ==='
