echo "=== round96 switch auto-unlock helper to persistent 30s monitor ==="
set -u
SRC=/var/mnt/rootfs/private/tmp/round96_macws_keychain_unlock.sh
PL=/var/mnt/rootfs/private/tmp/round96_com.macwsguide.keychain-unlock.plist
HELPER=/var/mnt/rootfs/usr/local/libexec/macws-keychain/unlock_login.sh
PLIST=/var/jb/usr/macOS/gui-launchd/com.macwsguide.keychain-unlock.plist
B=/var/jb/var/mobile/macpad_compatfix_20261220/backup
echo '--- unload old one-shot instance ---'
sudo -n launchctl unload "$PLIST" 2>/dev/null || true
sudo -n launchctl list 2>/dev/null | grep 'com.macwsguide.keychain-unlock' || echo unloaded_ok
sudo -n cp -p "$HELPER" "$B/keychain-unlock-once-r92.sh"
sudo -n cp -p "$PLIST" "$B/keychain-unlock-once-r92.plist"
echo '--- install new files ---'
sudo -n cp "$SRC" "$HELPER" || exit 1
sudo -n chown root:wheel "$HELPER" && sudo -n chmod 600 "$HELPER" || exit 1
sudo -n cp "$PL" "$PLIST" || exit 1
sudo -n chown root:wheel "$PLIST" && sudo -n chmod 644 "$PLIST" || exit 1
/var/jb/usr/bin/python3 -I -c 'import plistlib,sys; d=plistlib.load(open(sys.argv[1],"rb")); print("plist_ok", d["Label"], "RunAtLoad",d["RunAtLoad"], "KeepAlive",d["KeepAlive"])' "$PLIST" 2>&1
sudo -n /var/jb/bin/bash -n "$HELPER"; echo helper_bash_n_rc=$?
echo '--- load and observe running state ---'
sudo -n launchctl load "$PLIST"; echo LOAD_RC=$?
sleep 4
sudo -n launchctl list 2>/dev/null | grep 'com.macwsguide.keychain-unlock' || echo job_missing
sudo -n launchctl print user/501/com.macwsguide.keychain-unlock 2>&1 | grep -E 'state =|pid =|runs =|run interval|last exit code|program =|arguments =' | head -20
echo '--- log tail ---'
sudo -n tail -10 /var/jb/var/mobile/macws-keychain-unlock.log
echo '=== done ==='
