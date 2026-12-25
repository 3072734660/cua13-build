echo "=== round55 Local.plist and SystemCache module config/strings ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo --- Local.plist ---
plutil -p /System/Library/OpenDirectory/Configurations/Local.plist 2>&1 | head -120
echo --- Search.plist ---
plutil -p /System/Library/OpenDirectory/Configurations/Search.plist 2>&1 | head -60
echo --- SystemCache Info.plist ---
plutil -p /System/Library/OpenDirectory/Modules/SystemCache.bundle/Contents/Info.plist 2>&1 | head -80
echo --- SystemCache strings kauth/listener/env ---
strings -a /System/Library/OpenDirectory/Modules/SystemCache.bundle/Contents/MacOS/SystemCache 2>/dev/null | grep -iE "kauth|listener|OD_|DISABLE|identitysvc" | head -40
' 2>&1
echo host_rc=$?
echo '=== done ==='
