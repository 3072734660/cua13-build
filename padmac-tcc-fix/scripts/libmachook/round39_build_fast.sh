echo "=== BUILD LIBMACHOOK FAST ==="
cd /var/jb/var/mobile/macPad || exit 90
echo "start $(date)"
shasum -a 256 libmachook/Compatibility/MacWSIOKitRegistry.m
export THEOS=/var/jb/var/mobile/theos
echo "THEOS=$THEOS"
ls -l "$THEOS/makefiles/common.mk"
bash misc/build_on_ios.sh --fast-force
rc=$?
echo "BUILD_RC=$rc end $(date)"
shasum -a 256 /var/jb/usr/macOS/lib/libmachook.dylib /var/jb/usr/macOS/lib/libmachook_arm64.dylib /var/mnt/rootfs/usr/local/lib/libmachook.dylib /var/mnt/rootfs/usr/local/lib/libmachook_arm64.dylib
