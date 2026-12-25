echo "=== round60 reload AudioComponentRegistrar wrapper with OS_ACTIVITY debug ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-audio-component-registrar.plist
H=/var/mobile/round60_audio_registrar_wrapper_debug.plist
sudo -n launchctl unload "$P" 2>&1; echo unload_rc=$?
sleep 1
sudo -n cp "$H" "$P"; sudo -n chown root:wheel "$P"; sudo -n chmod 644 "$P"
sudo -n rm -f /var/jb/var/mobile/macos-audio-component-registrar.err /var/jb/var/mobile/macos-audio-component-registrar.out
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 3
echo '--- launchctl/ps ---'
sudo -n launchctl list 2>&1 | grep -Ei 'AudioComponent|audio-component' | head -10
ps -A -o pid=,etime=,stat=,command= | grep -Ei 'AudioComponentRegistrar' | grep -v grep | head -5
echo '--- err log (grep relevant) ---'
sudo -n grep -Ei 'error|fail|regist|check|mach|sandbox|deny|listen|bootstrap|xpc|bundle' /var/jb/var/mobile/macos-audio-component-registrar.err 2>/dev/null | head -30 | cut -c1-500
echo '--- err tail ---'
sudo -n tail -20 /var/jb/var/mobile/macos-audio-component-registrar.err 2>/dev/null | cut -c1-500
echo '=== done ==='
