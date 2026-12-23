echo "=== SIGN DISKIMAGESIOD AND RETRY ==="
echo "--- pre job state ---"
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -20
echo "--- sign_installed ---"
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh /var/mnt/rootfs/usr/libexec/diskimagesiod 2>&1 | tail -20
echo "--- after path sign (no-op?) ---"
sleep 2
echo "--- job state after sign ---"
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -20
ps -A -o pid=,etime=,command= 2>/dev/null | grep -i diskimagesiod | head -10
echo "--- try kickstart our job ---"
sudo -n launchctl kickstart -k user/501/com.macwsguide.macos-diskimagesiod 2>&1 | tail -5
sleep 2
sudo -n launchctl list 2>&1 | grep -Ei 'diskimagesiod' | head -20
ps -A -o pid=,etime=,command= 2>/dev/null | grep -i diskimagesiod | head -10
echo "--- err tail ---"
tail -20 /var/jb/var/mobile/com.macwsguide.macos-diskimagesiod.err 2>&1 | tail -15
echo "--- hdiutil create retry ---"
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'P=/private/tmp/cua13_r43_test.dmg; rm -f "$P"; hdiutil create -size 5m -fs HFS+ -volname CUA13R43 "$P"; echo rc=$?; ls -l "$P" 2>&1' 2>&1 | tail -20
