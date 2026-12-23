echo "=== SIGN DISKIMAGESIOD COPY AND INSTALL ==="
ORIG=/var/mnt/rootfs/usr/libexec/diskimagesiod
D=/var/mnt/rootfs/private/tmp/r43_diskimagesiod_sign
B=/var/jb/var/mobile/r43_diskimagesiod_pre_sign
sudo -n cp -p "$ORIG" "$B"
echo "old sha256:"
shasum -a 256 "$B"
echo "old cdhash:"
/var/jb/usr/bin/ldid -arch arm64e -h "$B" 2>&1 | grep CDHash
sudo -n rm -rf "$D"
sudo -n mkdir -p "$D"
sudo -n cp -p "$ORIG" "$D/diskimagesiod"
echo "--- sign temporary directory ---"
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh "$D" 2>&1 | tail -15
echo "new cdhash:"
/var/jb/usr/bin/ldid -arch arm64e -h "$D/diskimagesiod" 2>&1 | grep CDHash
echo "--- install signed copy ---"
sudo -n rm -f "$ORIG"
sudo -n cp -p "$D/diskimagesiod" "$ORIG"
sudo -n chown root:wheel "$ORIG"
sudo -n chmod 755 "$ORIG"
ls -l "$ORIG"
echo "--- restart our job ---"
sudo -n launchctl kickstart -k user/501/com.macwsguide.macos-diskimagesiod 2>&1 | tail -3
sleep 3
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -20
ps -A -o pid=,etime=,command= 2>/dev/null | grep -i diskimagesiod | head -10
echo "--- err tail ---"
tail -30 /var/jb/var/mobile/com.macwsguide.macos-diskimagesiod.err 2>&1 | tail -20
echo "--- hdiutil create retry ---"
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'P=/private/tmp/cua13_r43_test.dmg; rm -f "$P"; hdiutil create -size 5m -fs HFS+ -volname CUA13R43 "$P"; echo rc=$?; ls -l "$P" 2>&1' 2>&1 | tail -20
