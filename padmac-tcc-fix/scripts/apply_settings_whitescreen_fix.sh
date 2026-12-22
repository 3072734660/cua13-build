#!/var/jb/bin/bash
# Re-apply the Settings pane white-screen fix on padmac (host iPadOS shell, not inside chroot).
# Must run as root (sudo). Idempotent. Does not modify host iOS's /private/var/mobile.
# Discovered 2026-12-22; see SETTINGS_WHITE_SCREEN_FIXED_20261222.md.
set -e

ROOTFS=/var/mnt/rootfs
MOBILE="$ROOTFS/private/var/mobile"

mkdir -p "$MOBILE/Containers/Data/PluginKitPlugin"
chmod 711 \
    "$MOBILE" \
    "$MOBILE/Containers" \
    "$MOBILE/Containers/Data" \
    "$MOBILE/Containers/Data/PluginKitPlugin"

ALIAS_ROOT="$ROOTFS/private/var/mnt/rootfs"
ALIAS="$ALIAS_ROOT/System"
mkdir -p "$ALIAS_ROOT"
if [ -L "$ALIAS" ]; then
    [ "$(readlink "$ALIAS")" = "/System" ] || { echo "ERROR: unexpected symlink: $ALIAS" >&2; exit 1; }
elif [ -e "$ALIAS" ]; then
    echo "ERROR: refusing to replace non-symlink: $ALIAS" >&2
    exit 1
else
    ln -s /System "$ALIAS"
fi

echo "OK: settings sandbox path permissions + vnode alias applied."
echo "Restart System Settings for the running app to pick this up."
