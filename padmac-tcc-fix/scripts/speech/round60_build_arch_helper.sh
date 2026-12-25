echo "=== round60 build universal arm64+arm64e helper and test arch flag ==="
timeout 45 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
cd /private/tmp
/usr/local/bin/cc -arch arm64 -arch arm64e /private/tmp/round60_self_arch.c -o /private/tmp/round60_self_arch_bin 2>/private/tmp/round60_cc.err
echo cc_rc=$?
head -10 /private/tmp/round60_cc.err
file /private/tmp/round60_self_arch_bin 2>&1 | cut -c1-400
echo -n "direct: "; /private/tmp/round60_self_arch_bin 2>&1 | tail -1
echo -n "arch -arm64e: "; /usr/bin/arch -arm64e /private/tmp/round60_self_arch_bin 2>&1 | tail -1
echo -n "arch -arm64: "; /usr/bin/arch -arm64 /private/tmp/round60_self_arch_bin 2>&1 | tail -1
' 2>&1
echo host_rc=$?
