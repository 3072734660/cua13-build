echo "=== round60 unload/remove temporary AudioComponentRegistrar wrapper ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-audio-component-registrar.plist
if [ -e "$P" ]; then
  sudo -n launchctl unload "$P" 2>&1; echo unload_rc=$?
  sudo -n rm -f "$P"; echo removed_plist
fi
sleep 1
echo '--- launchctl/ps after rollback ---'
sudo -n launchctl list 2>&1 | grep -Ei 'AudioComponent|audio-component|opendirectory' | head -10
ps -A -o pid=,etime=,command= | grep -Ei 'AudioComponentRegistrar|/usr/libexec/opendirectoryd' | grep -v grep | head -10
echo '--- dscl still works ---'
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'dscl . -list /Users | wc -l' 2>&1 | tail -3
echo '=== done ==='
