echo "=== BACKUP LIBMACHOOK BEFORE CFEQUAL FIX ==="
B=/var/jb/var/mobile/cfeq_fix_backup_20261224
sudo -n mkdir -p "$B"
sudo -n cp -p /var/jb/usr/macOS/lib/libmachook.dylib "$B/libmachook.host.arm64e.dylib"
sudo -n cp -p /var/jb/usr/macOS/lib/libmachook_arm64.dylib "$B/libmachook.host.arm64.dylib"
sudo -n cp -p /var/mnt/rootfs/usr/local/lib/libmachook.dylib "$B/libmachook.rootfs.arm64e.dylib"
sudo -n cp -p /var/mnt/rootfs/usr/local/lib/libmachook_arm64.dylib "$B/libmachook.rootfs.arm64.dylib"
ls -l "$B"
shasum -a 256 "$B"/*
ls -l /var/jb/usr/macOS/lib/libmachook*.dylib /var/mnt/rootfs/usr/local/lib/libmachook*.dylib
