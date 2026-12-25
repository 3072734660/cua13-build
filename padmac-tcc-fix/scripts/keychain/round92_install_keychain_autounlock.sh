echo "=== round92 install keychain auto-unlock (backup-first) ==="
set -u
GUI=/var/jb/usr/macOS/bin/macos_gui.sh
NEW=/var/mnt/rootfs/private/tmp/round92_macos_gui.new.sh
SRC=/var/mnt/rootfs/private/tmp/round92_macws_keychain_unlock.sh
PL=/var/mnt/rootfs/private/tmp/round92_com.macwsguide.keychain-unlock.plist
HELPER_DIR=/var/mnt/rootfs/usr/local/libexec/macws-keychain
HELPER="$HELPER_DIR/unlock_login.sh"
PLIST_DIR=/var/jb/usr/macOS/gui-launchd
PLIST="$PLIST_DIR/com.macwsguide.keychain-unlock.plist"
B=/var/jb/var/mobile/macpad_compatfix_20261220/backup/macos_gui.sh.before-keychain-autounlock-r92
echo '--- pre-state ---'
sudo -n ls -l "$GUI" /var/mnt/rootfs/Users/root/Library/Keychains/login.keychain-db | head -4
sudo -n shasum -a 256 "$GUI" | head -1
echo '--- backup ---'
sudo -n cp -p "$GUI" "$B" || exit 1
sudo -n shasum -a 256 "$B" | head -1
echo '--- validate staged macos_gui ---'
sudo -n /var/jb/bin/bash -n "$NEW"; echo staged_bash_n_rc=$?
sudo -n shasum -a 256 "$NEW" | head -1
echo '--- install helper/plist ---'
sudo -n mkdir -p "$HELPER_DIR" || exit 1
sudo -n cp "$SRC" "$HELPER" || exit 1
sudo -n chown root:wheel "$HELPER_DIR" "$HELPER" || exit 1
sudo -n chmod 755 "$HELPER_DIR" || exit 1
sudo -n chmod 600 "$HELPER" || exit 1
sudo -n mkdir -p "$PLIST_DIR" || exit 1
sudo -n cp "$PL" "$PLIST" || exit 1
sudo -n chown root:wheel "$PLIST" || exit 1
sudo -n chmod 644 "$PLIST" || exit 1
echo '--- validate plist XML ---'
/var/jb/usr/bin/python3 -I -c 'import plistlib,sys; d=plistlib.load(open(sys.argv[1],"rb")); print("plist_ok", d["Label"], d["RunAtLoad"], d["StartInterval"])' "$PLIST" 2>&1
echo '--- install patched macos_gui and verify ---'
sudo -n cp "$NEW" "$GUI" || exit 1
sudo -n chown root:wheel "$GUI" || exit 1
sudo -n chmod 755 "$GUI" || exit 1
sudo -n shasum -a 256 "$GUI" | head -1
sudo -n /var/jb/bin/bash -n "$GUI"; echo installed_bash_n_rc=$?
echo '--- installed files ---'
sudo -n ls -l "$GUI" "$HELPER" "$HELPER_DIR" "$PLIST" "$B" | head -8
echo '=== install done ==='
