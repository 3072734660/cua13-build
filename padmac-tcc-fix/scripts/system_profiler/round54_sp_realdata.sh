echo "=== round54 system_profiler real datatype tests ==="
timeout 90 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo --- datatype names relevant ---
grep -E "SP(Hardware|Software|Displays|Applications)DataType" /private/tmp/sp54b_out.txt
echo --- SPHardwareDataType ---
system_profiler SPHardwareDataType >/private/tmp/sp54_hw.txt 2>/private/tmp/sp54_hw_err.txt; rc=$?; echo hw_rc=$rc
wc -c /private/tmp/sp54_hw.txt /private/tmp/sp54_hw_err.txt
head -35 /private/tmp/sp54_hw.txt
head -5 /private/tmp/sp54_hw_err.txt
echo --- SPSoftwareDataType ---
system_profiler SPSoftwareDataType >/private/tmp/sp54_sw.txt 2>/private/tmp/sp54_sw_err.txt; rc2=$?; echo sw_rc=$rc2
wc -c /private/tmp/sp54_sw.txt /private/tmp/sp54_sw_err.txt
head -25 /private/tmp/sp54_sw.txt
head -5 /private/tmp/sp54_sw_err.txt
' 2>&1
echo host_rc=$?
echo '=== done ==='
