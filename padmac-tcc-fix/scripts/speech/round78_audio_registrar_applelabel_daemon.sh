echo "=== round78 original label + -daemon AudioComponentRegistrar test ==="
for h in b286a57e3b532e7c5a8b54ab55a0ed3207ea9e0a fcbb077ed11a81a2c43322cd626c21f0d245f7fe; do
  echo -n "trust $h: "; sudo -n /var/jb/usr/bin/jbctl trustcache add "$h" 2>&1 | tail -1
done
P=/var/jb/usr/macOS/LaunchDaemons/com.apple.audio.AudioComponentRegistrar.plist
H=/var/mobile/round78_audio_registrar_applelabel_daemon.plist
if [ -e "$P" ]; then echo EXISTING_PLIST_ABORT; exit 1; fi
echo '--- before -----'
sudo -n launchctl list 2>&1 | grep -Ei 'AudioComponent' | head -10
sudo -n cp "$H" "$P"; sudo -n chown root:wheel "$P"; sudo -n chmod 644 "$P"
sudo -n rm -f /var/jb/var/mobile/macos-audio-component-registrar.err /var/jb/var/mobile/macos-audio-component-registrar.out
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 2
sudo -n launchctl list 2>&1 | grep -Ei 'AudioComponent' | head -10
ps -A -o pid=,etime=,command= | grep -Ei 'AudioComponentRegistrar' | grep -v grep | head -5
echo '--- say Fred/Albert test (8s each) ---'
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round60_say_voices_test.py' 2>&1 | tail -10
echo '--- state after ---'
sudo -n launchctl list 2>&1 | grep -Ei 'AudioComponent' | head -10
ps -A -o pid=,etime=,command= | grep -Ei 'AudioComponentRegistrar|/usr/bin/say' | grep -v grep | head -5
echo '--- cleanup unload/remove ---'
sudo -n launchctl unload "$P" 2>&1; echo unload_rc=$?
sudo -n rm -f "$P"; echo remove_rc=$?
sudo -n launchctl list 2>&1 | grep -Ei 'AudioComponent' | head -10
echo '=== done ==='
