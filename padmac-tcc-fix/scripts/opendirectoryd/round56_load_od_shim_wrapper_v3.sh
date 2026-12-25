echo "=== round56 install launcher script, load v2 opendirectoryd wrapper, test dscl ==="
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'chmod 755 /private/tmp/r56_od_shim_launcher.sh; ls -l /private/tmp/r56_od_shim_launcher.sh /private/tmp/libod_identitysvc_shim.dylib' 2>&1
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-opendirectoryd.plist
H=/var/mobile/round56_od_wrapper_v3.plist
if [ -e "$P" ]; then echo 'EXISTING_PLIST_PRESENT-ABORT'; exit 1; fi
sudo -n cp "$H" "$P"; sudo -n chown root:wheel "$P"; sudo -n chmod 644 "$P"
sudo -n rm -f /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.out
sudo -n launchctl load "$P" 2>&1; echo load_rc=$?
sleep 2
echo '--- after load launchctl/ps ---'
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -10
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
echo '--- shim log count / err tail ---'
sudo -n grep -a -c 'padmac-shim' /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err 2>/dev/null | head -2
sudo -n tail -10 /var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err 2>/dev/null | cut -c1-300
echo '--- dscl with 8s subprocess timeout ---'
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round56_dscl_client.py' 2>&1 | tail -25
echo '--- after dscl state ---'
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory' | head -10
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd' | grep -v grep | head -5
echo '=== done ==='

