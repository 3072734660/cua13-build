echo "=== round60 trust + load temporary AudioComponentRegistrar wrapper ==="
for h in b286a57e3b532e7c5a8b54ab55a0ed3207ea9e0a fcbb077ed11a81a2c43322cd626c21f0d245f7fe; do
  echo -n "trust $h: "; sudo -n /var/jb/usr/bin/jbctl trustcache add "$h" 2>&1; echo rc=$?
done
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-audio-component-registrar.plist
H=/var/mobile/round60_audio_registrar_wrapper.plist
if [ -e "$P" ]; then echo EXISTING_PLIST_ABORT; exit 1; fi
sudo -n cp "$H" "$P"; sudo -n chown root:wheel "$P"; sudo -n chmod 644 "$P"
sudo -n rm -f /var/jb/var/mobile/macos-audio-component-registrar.err /var/jb/var/mobile/macos-audio-component-registrar.out
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 2
echo '--- launchctl/ps ---'
sudo -n launchctl list 2>&1 | grep -Ei 'AudioComponent|macos-audio-component' | head -10
ps -A -o pid=,etime=,stat=,command= | grep -Ei 'AudioComponentRegistrar' | grep -v grep | head -5
echo '--- err log ---'
sudo -n tail -20 /var/jb/var/mobile/macos-audio-component-registrar.err 2>&1 | cut -c1-500
echo '--- re-test say Fred/Albert (subprocess 8s timeout each) ---'
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round60_say_voices_test.py' 2>&1 | tail -12
echo '--- state after say ---'
sudo -n launchctl list 2>&1 | grep -Ei 'AudioComponent|opendirectory' | head -10
ps -A -o pid=,etime=,command= | grep -Ei 'AudioComponentRegistrar|/usr/bin/say' | grep -v grep | head -5
echo '=== done ==='
