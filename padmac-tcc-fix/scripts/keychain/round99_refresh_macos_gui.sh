echo "=== round99 refresh macos_gui comment version ==="
sudo -n /var/jb/bin/bash -n /var/mnt/rootfs/private/tmp/round99_macos_gui.new.sh; echo syntax_rc=$?
sudo -n cp /var/mnt/rootfs/private/tmp/round99_macos_gui.new.sh /var/jb/usr/macOS/bin/macos_gui.sh || exit 1
sudo -n chown root:wheel /var/jb/usr/macOS/bin/macos_gui.sh
sudo -n chmod 755 /var/jb/usr/macOS/bin/macos_gui.sh
sudo -n shasum -a 256 /var/jb/usr/macOS/bin/macos_gui.sh
sudo -n shasum -a 256 /var/jb/var/mobile/macpad_compatfix_20261220/backup/macos_gui.sh.before-keychain-autounlock-r92
