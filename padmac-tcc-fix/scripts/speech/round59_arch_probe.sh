echo "=== round59 actual architecture and plugin build versions ==="
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo -n "uname_m="; uname -m
echo -n "sysctl_hw_cputype="; sysctl -n hw.cputype 2>/dev/null
echo -n "sysctl_hw_cpusubtype="; sysctl -n hw.cpusubtype 2>/dev/null
echo "arch_cmd=$(arch 2>&1)"
echo -n "ps_self_arch="; ps -p $$ -o arch= 2>&1 | head -1
/usr/bin/arch -arm64e /usr/bin/true 2>&1; echo arch_arm64e_rc=$?
/usr/bin/arch -arm64 /usr/bin/true 2>&1; echo arch_arm64_rc=$?
/usr/bin/arch -x86_64 /usr/bin/true 2>&1; echo arch_x86_rc=$?
echo --- otool maui build ---
otool -l /System/Library/TTSPlugins/MauiTTSSpeechBundle.speechbundle/Contents/MacOS/MauiTTSSpeechBundle 2>/dev/null | grep -A5 -E "LC_BUILD_VERSION|LC_VERSION_MIN" | head -16
echo --- otool say build ---
otool -l /usr/bin/say 2>/dev/null | grep -A5 -E "LC_BUILD_VERSION|LC_VERSION_MIN" | head -16
' 2>&1
echo host_rc=$?
