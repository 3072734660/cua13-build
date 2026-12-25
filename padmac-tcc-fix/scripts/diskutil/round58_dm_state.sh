sudo -n launchctl list 2>&1 | grep -Ei 'diskmanagement|mds|opendirectory' | head -20
sudo -n ls -l /var/jb/usr/macOS/LaunchDaemons/ 2>&1 | grep -Ei 'diskmanagement|mds' | head -10
ps -A -o pid=,etime=,command= | grep -Ei 'diskmanagement|mds|opendirectory' | grep -v grep | head -20
