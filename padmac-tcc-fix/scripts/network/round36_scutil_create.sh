echo "=== SCUTIL CREATE MIN PREFS ==="
sudo -n touch /var/mnt/rootfs/private/tmp/cua13_r36_minprefs.plist
sudo -n chown 0:0 /var/mnt/rootfs/private/tmp/cua13_r36_minprefs.plist
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'printf "d.init\nd.add Version # 1\nd.add Foo bar\nset /\ncommit\nquit\n" | scutil --prefs /private/tmp/cua13_r36_minprefs.plist' > /var/mobile/round36_scutil_create.log 2>&1
echo "scutil_rc=$?"
wc -c /var/mobile/round36_scutil_create.log
head -40 /var/mobile/round36_scutil_create.log
ls -l /var/mnt/rootfs/private/tmp/cua13_r36_minprefs.plist 2>&1
head -80 /var/mnt/rootfs/private/tmp/cua13_r36_minprefs.plist 2>&1
