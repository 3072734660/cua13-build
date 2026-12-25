echo "=== round77 final state snapshot ==="
uptime
ps -A -o pid=,etime=,%cpu=,command= | grep -E '/usr/libexec/opendirectoryd|/usr/libexec/diskarbitrationd|diskmanagementd|Support/mds|mds_stores|SpringBoard.app/SpringBoard|/usr/libexec/securityd' | grep -v grep | head -15
echo '--- launchctl custom/relevant ---'
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagementd|diskarbitration|mds|opendirectory|macwsguide.macos' | head -25
echo '--- chroot core checks ---'
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
dscl . -list /Users >/private/tmp/r77_dscl.out 2>/private/tmp/r77_dscl.err; echo dscl_rc=$?
/private/var/root/Desktop/llm-tools/venv/bin/python -c "print(\"dscl_lines\",len(open(\"/private/tmp/r77_dscl.out\").read().splitlines()))"
diskutil list >/private/tmp/r77_dl.out 2>/private/tmp/r77_dl.err; echo diskutil_list_rc=$?
diskutil info disk0 >/private/tmp/r77_di.out 2>/private/tmp/r77_di.err; echo diskutil_info_rc=$?
/private/var/root/Desktop/llm-tools/venv/bin/python -c "print(\"diskutil_list_lines\",len(open(\"/private/tmp/r77_dl.out\").read().splitlines()))"
mdutil -s / 2>&1 | head -3
' 2>&1 | tail -14
echo '=== done ==='
