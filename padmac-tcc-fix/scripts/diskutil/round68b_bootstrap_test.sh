echo "=== round68b bootstrap_look_up via task_get_special_port ==="
sudo -n launchctl list 2>&1 | grep -Ei 'opendirectory|diskarbitration|diskmanagement|mds' | head -15
P=/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist
sudo -n launchctl load "$P" 2>&1; echo load_dm_rc=$?
sleep 2
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/var/root/Desktop/llm-tools/venv/bin/python /private/tmp/round68b_bootstrap_lookup.py' 2>&1
echo '--- unload dm ---'
sudo -n launchctl unload "$P" 2>&1; echo unload_rc=$?
sleep 1
sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|diskarbitration|mds|opendirectory' | head -15
echo '=== done ==='
