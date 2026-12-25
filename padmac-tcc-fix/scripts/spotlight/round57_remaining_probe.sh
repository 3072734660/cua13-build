echo "=== round57 remaining issue quick probe ==="
timeout 45 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo --- hdiutil info ---; timeout_placeholder=1; hdiutil info >/private/tmp/r57_hdi_info.out 2>/private/tmp/r57_hdi_info.err; echo hdiinfo_rc=$?; wc -c /private/tmp/r57_hdi_info.out /private/tmp/r57_hdi_info.err; head -4 /private/tmp/r57_hdi_info.err
echo --- mdutil -s / ---; mdutil -s / 2>&1 | head -6; echo mdutil_rc=${PIPESTATUS[0]}
echo --- processes ---; ps -A -o pid=,etime=,command= | grep -E "mds|diskimagesiod|opendirectoryd|securityd" | grep -v grep | head -15
echo --- dirs ---; ls -ld /.Spotlight-V100 /System/Volumes/Data/.Spotlight-V100 2>&1 | head -5
echo --- spotlight importer count ---; find /System/Library/Spotlight -maxdepth 1 -name "*.mdimporter" -type d 2>/dev/null | wc -l
' 2>&1
echo host_rc=$?
echo '--- launchctl relevant ---'; sudo -n launchctl list 2>&1 | grep -Ei 'mds|diskimagesiod|opendirectoryd' | head -20
echo '=== done ==='
