echo "=== round97 resident unlock monitor: timer + securityd restart recovery ==="
date
LOG=/var/jb/var/mobile/macws-keychain-unlock.log
echo '--- before: timer log and securityd pid ---'
sudo -n grep -E '^2026-|^macws-keychain-unlock' "$LOG" | tail -4
before=$(sudo -n launchctl list 2>/dev/null | awk '$3=="com.macwsguide.securityd"{print $1}')
echo "macos_securityd_pid_before=$before"
old_sb=$(ps -A -o pid=,command= | awk '/SpringBoard.app\/SpringBoard/{print $1; exit}')
echo "springboard_before=$old_sb"
echo '--- wait 35s for the monitor to tick once ---'
sleep 35
echo "timestamped_ready_count=$(sudo -n grep -c '^2026-.*macws-keychain-unlock ready' "$LOG" 2>/dev/null)"
sudo -n grep -E '^2026-' "$LOG" | tail -3
echo '--- stop only macOS securityd (not host securityd) ---'
case "$before" in
  ''|*[!0-9]*) echo "bad securityd pid"; exit 1 ;;
esac
sudo -n kill -TERM "$before"; echo KILL_RC=$?
sleep 2
after_kill=$(sudo -n launchctl list 2>/dev/null | awk '$3=="com.macwsguide.securityd"{print $1}')
echo "macos_securityd_pid_just_after_kill=$after_kill"
echo '--- wait up to 45s for monitor tick to on-demand start/unlock securityd ---'
sleep 45
after=$(sudo -n launchctl list 2>/dev/null | awk '$3=="com.macwsguide.securityd"{print $1}')
echo "macos_securityd_pid_after_wait=$after"
echo "timestamped_ready_count_now=$(sudo -n grep -c '^2026-.*macws-keychain-unlock ready' "$LOG" 2>/dev/null)"
sudo -n grep -E '^2026-' "$LOG" | tail -8
echo '--- job rows and processes ---'
sudo -n launchctl list 2>/dev/null | grep -E 'com.macwsguide.securityd|com.macwsguide.keychain-unlock|com.apple.securityd' | head -6
ps -A -o pid=,etime=,command= | grep -E '/usr/sbin/securityd|/usr/libexec/securityd|SpringBoard.app/SpringBoard' | grep -v grep | head -6
echo '--- chroot keychain write/read/delete after securityd restart ---'
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
K=/Users/root/Library/Keychains/login.keychain-db
security show-keychain-info "$K" >/private/tmp/r97_info.out 2>/private/tmp/r97_info.err; echo INFO_RC=$?; cat /private/tmp/r97_info.out /private/tmp/r97_info.err | head -2
SVC=cua13.r97.restartprobe; ACC=cua13-r97; PW=r97-temp-pass
security add-generic-password -A -s "$SVC" -a "$ACC" -w "$PW" "$K" >/private/tmp/r97_add.out 2>/private/tmp/r97_add.err; echo ADD_RC=$?; head -2 /private/tmp/r97_add.err
security find-generic-password -s "$SVC" -a "$ACC" -w "$K" >/private/tmp/r97_find.out 2>/private/tmp/r97_find.err; echo FIND_RC=$?; head -1 /private/tmp/r97_find.out; head -2 /private/tmp/r97_find.err
security delete-generic-password -s "$SVC" -a "$ACC" "$K" >/private/tmp/r97_del.out 2>/private/tmp/r97_del.err; echo DELETE_RC=$?; tail -1 /private/tmp/r97_del.out; head -2 /private/tmp/r97_del.err
' 2>&1 | tail -15
echo '--- final process snapshot ---'
uptime
ps -A -o pid=,etime=,command= | grep -E 'SpringBoard.app/SpringBoard|/usr/libexec/securityd|/usr/sbin/securityd' | grep -v grep | head -6
echo '=== done ==='
