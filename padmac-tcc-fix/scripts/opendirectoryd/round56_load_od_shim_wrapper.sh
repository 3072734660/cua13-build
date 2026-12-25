echo "=== round56 load temporary opendirectoryd wrapper with identitysvc shim ==="
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-opendirectoryd.plist
H=/var/mobile/round56_od_wrapper.plist
sudo -n ls -l "$H" "$P" 2>&1 | head -5
echo '--- before launchctl/ps ---'
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -10
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
if [ -e "$P" ]; then echo 'EXISTING_PLIST_PRESENT-ABORT'; exit 1; fi
sudo -n cp "$H" "$P"
sudo -n chown root:wheel "$P"
sudo -n chmod 644 "$P"
sudo -n rm -f /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.out
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 2
echo '--- after load launchctl/ps ---'
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -10
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
echo '--- wrapper err tail ---'
sudo -n tail -25 /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err 2>&1 | cut -c1-350
echo '--- dscl with 8s subprocess timeout ---'
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round56_dscl_client.py' 2>&1 | tail -25
echo '--- after dscl state ---'
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -10
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
echo '=== done ==='
