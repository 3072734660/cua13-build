echo "=== round98 macOS securityd SIGKILL -> on-demand recovery ==="
date
LOG=/var/jb/var/mobile/macws-keychain-unlock.log
pid=$(sudo -n launchctl list 2>/dev/null | awk '$3=="com.macwsguide.securityd"{print $1}')
echo "macos_securityd_pid=$pid"
case "$pid" in
  ''|*[!0-9]*) echo "bad pid"; exit 1 ;;
esac
before_lines=$(sudo -n grep -c '^2026-.*macws-keychain-unlock ready' "$LOG")
echo "ready_lines_before=$before_lines"
sudo -n kill -KILL "$pid"; echo KILL_RC=$?
sleep 1
echo '--- immediate state ---'
sudo -n launchctl list 2>/dev/null | grep -E 'com.macwsguide.securityd|com.macwsguide.keychain-unlock' | head -4
ps -A -o pid=,etime=,command= | grep -E '/usr/sbin/securityd|/usr/libexec/securityd' | grep -v grep | head -5
echo '--- wait up to 45s for monitor cycle ---'
sleep 45
echo '--- after wait ---'
sudo -n launchctl list 2>/dev/null | grep -E 'com.macwsguide.securityd|com.macwsguide.keychain-unlock|com.apple.securityd' | head -5
ps -A -o pid=,etime=,command= | grep -E '/usr/sbin/securityd|/usr/libexec/securityd|SpringBoard.app/SpringBoard' | grep -v grep | head -5
sudo -n grep -c '^2026-.*macws-keychain-unlock ready' "$LOG"
sudo -n grep -E '^2026-.*(ready|attempt|failed)' "$LOG" | tail -8
echo '--- keychain read/write after recovery ---'
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
K=/Users/root/Library/Keychains/login.keychain-db
security show-keychain-info "$K" >/private/tmp/r98_info.out 2>/private/tmp/r98_info.err; echo INFO_RC=$?; cat /private/tmp/r98_info.out /private/tmp/r98_info.err | head -2
SVC=cua13.r98.sigkillprobe; ACC=cua13-r98; PW=r98-temp-pass
security add-generic-password -A -s "$SVC" -a "$ACC" -w "$PW" "$K" >/private/tmp/r98_add.out 2>/private/tmp/r98_add.err; echo ADD_RC=$?; head -2 /private/tmp/r98_add.err
security find-generic-password -s "$SVC" -a "$ACC" -w "$K" >/private/tmp/r98_find.out 2>/private/tmp/r98_find.err; echo FIND_RC=$?; head -1 /private/tmp/r98_find.out; head -2 /private/tmp/r98_find.err
security delete-generic-password -s "$SVC" -a "$ACC" "$K" >/private/tmp/r98_del.out 2>/private/tmp/r98_del.err; echo DELETE_RC=$?; tail -1 /private/tmp/r98_del.out; head -2 /private/tmp/r98_del.err
' 2>&1 | tail -15
echo '--- final snapshot ---'
uptime
ps -A -o pid=,etime=,command= | grep -E 'SpringBoard.app/SpringBoard|/usr/libexec/securityd|/usr/sbin/securityd' | grep -v grep | head -6
echo '=== done ==='
