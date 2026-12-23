#!/var/jb/bin/bash
# padmac shared folders (2026-12-11). Run as root (LaunchDaemon com.macpad.shared-folders
# at jailbreak start, and again by macos_gui.sh). Idempotent.
#   iPad Files app → On My iPad → padmac → 桌面 / 文稿 / 下载
#       = live view of macOS /var/root/Desktop, Documents, Downloads (the data stays in macOS).
#       Every existing non-hidden top-level user folder is included; Library and Pictures
#       are excluded because they hold private state or an already reverse-mapped photo index.
#       iPadOS 16 kernel bindfs is read-only, so the Files app can browse/copy/share
#       these but not change them; macOS keeps full read-write access.  Nested additions are
#       visible immediately through the same mount; a deletion may leave a stale dentry until
#       the explicit `refresh` mode remounts the affected directory.
#   iPad Files app → padmac → 放入 macOS  (inbox, writable)
#       anything put here is moved into macOS ~/Downloads by `macws_shared_folders.sh inbox`
#       (LaunchDaemon com.macpad.shared-inbox, WatchPaths on the inbox).
#   macOS ~/Pictures/iPad 照片/YYYY-MM/<original name>  = read-only links to every
#       non-hidden iPad photo/video (DCIM + iCloud PhotoData/CPLAssets).
# Undo: macws-bindmount -u <target> for each target below; nothing is copied or moved.
export PATH=/var/jb/usr/bin:/var/jb/usr/sbin:/var/jb/bin:/usr/bin:/usr/sbin:/bin:/sbin
R=/var/mnt/rootfs
R=${MACPAD_SHARED_ROOTFS:-$R}
B=${MACPAD_SHARED_BINDMOUNT:-/var/jb/usr/macOS/bin/macws-bindmount}
HOMEDIR=$R/private/var/root
MODE=${1:-share}
log() { echo "$(date '+%F %T') [macws-shared-folders] $*"; }

# Explicit user-visible top-level mappings.  Aliases are for the familiar
# Chinese names; any other non-hidden directory created in the macOS home is
# mapped under its own name on the next run.  Symlinks, Library and Pictures
# are deliberately excluded: a symlink can escape the mapped namespace, and
# Pictures contains iPad-side bind mounts that do not resolve through a
# second bind mount from the Files side.
mapping_entries() {
    local item name
    printf '%s\t%s\n' "$HOMEDIR/Desktop" '桌面'
    printf '%s\t%s\n' "$HOMEDIR/Documents" '文稿'
    printf '%s\t%s\n' "$HOMEDIR/Downloads" '下载'
    for item in "$HOMEDIR"/*; do
        [ -d "$item" ] && [ ! -L "$item" ] || continue
        name=${item##*/}
        case "$name" in
            Desktop|Documents|Downloads|Library|Pictures|桌面|文稿|下载|图片) continue ;;
        esac
        printf '%s\t%s\n' "$item" "$name"
    done
}

if [ "$MODE" = plan ]; then
    mapping_entries
    exit 0
fi

[ -d "$R/System/Library/CoreServices/Finder.app" ] || { log "macOS rootfs missing; nothing to do"; exit 0; }
[ -x "$B" ] || { log "missing $B"; exit 1; }

# "On My iPad" storage = the app group of com.apple.FileProvider.LocalStorage.
# Resolved once with a single python3 scan and cached: the inbox job runs often.
CACHE=${MACPAD_SHARED_FILES_CACHE:-/var/jb/var/mobile/.macpad-files-storage-path}
FPS=$(cat "$CACHE" 2>/dev/null)
if [ ! -d "$FPS" ]; then
    FPS=$(python3 - <<'PY'
import glob, plistlib
for meta in glob.glob("/var/mobile/Containers/Shared/AppGroup/*/.com.apple.mobile_container_manager.metadata.plist"):
    try:
        if plistlib.load(open(meta, "rb")).get("MCMMetadataIdentifier") == "group.com.apple.FileProvider.LocalStorage":
            print(meta.rsplit("/", 1)[0] + "/File Provider Storage"); break
    except Exception:
        pass
PY
)
    [ -d "$FPS" ] && printf '%s\n' "$FPS" > "$CACHE"
fi
[ -d "$FPS" ] || { log "Files app local storage not found"; exit 1; }
FPS=$(realpath "$FPS" 2>/dev/null) || { log "Files app local storage path cannot be resolved"; exit 1; }

INBOX="$FPS/padmac/放入 macOS"

mapping_is_read_only() {
    local src dst
    src=$(realpath "$1" 2>/dev/null) || return 1
    dst=$(realpath "$2" 2>/dev/null) || return 1
    mount | grep -F "$src on $dst (" | grep -q 'read-only'
}

# One-way live view.  -r is explicit: the helper's default is read-write,
# even though this kernel currently enforces read-only for bindfs.  Do not
# chmod the source: mounting must not widen the user's macOS directory modes.
share_ro() {
    local src="$1" label="$2" dst
    case "$label" in ''|*/*|.|..) log "invalid mapping name: $label"; return 1 ;; esac
    dst="$FPS/padmac/$label"
    [ -L "$src" ] && { log "refusing symlinked source: $src"; return 1; }
    [ -L "$dst" ] && { log "refusing symlinked target: $dst"; return 1; }
    mkdir -p "$src" "$dst" || { log "cannot create mapping directories for $label"; return 1; }
    "$B" -r "$src" "$dst" || { log "mount failed for $label"; return 1; }
    mapping_is_read_only "$src" "$dst" ||
        { log "mapping verification failed (not read-only bindfs): $label -> $dst"; return 1; }
}

# FileProvider.LocalStorage cannot enumerate the bindfs mount points on this iPadOS.
# Keep a hardlink mirror of every top-level Desktop directory at the Files root
# (same inodes; no file data copied) so the Files app can see all six folders.
# Refreshed only when the Desktop directory state changed (or every 6 hours),
# not on every 30-minute share run.
sync_desktop_mirrors() {
    local src label dst new failed=0
    for src in "$HOMEDIR/Desktop"/*; do
        [ -d "$src" ] && [ ! -L "$src" ] || continue
        label=${src##*/}
        case "$label" in ''|*/*|.|..) continue ;; esac
        case "$label" in 桌面|文稿|下载|放入\ macOS) continue ;; esac
        dst="$FPS/padmac/$label"
        if [ -L "$dst" ]; then log "refusing symlinked desktop mirror: $dst"; failed=1; continue; fi
        if mount | grep -qF " on $dst ("; then log "desktop mirror skips unexpected mount: $label"; continue; fi
        new="$FPS/padmac/.${label}.mirror-new"
        rm -rf -- "$new" || { failed=1; continue; }
        if ! cp -al -- "$src" "$new"; then
            log "desktop mirror copy failed: $label"
            rm -rf -- "$new"
            failed=1
            continue
        fi
        if [ -d "$dst" ]; then
            rm -rf -- "$dst" || { log "desktop mirror old remove failed: $label"; rm -rf -- "$new"; failed=1; continue; }
        fi
        if ! mv -- "$new" "$dst"; then log "desktop mirror swap failed: $label"; failed=1; continue; fi
        log "desktop mirror synced: $label"
    done
    # Remove mirrors whose Desktop source has been deleted/renamed.  The mirror
    # root is sticky and root-owned; no other plain top-level directories are
    # expected there (new iPad-created folders are adopted below).
    for dst in "$FPS/padmac"/*; do
        [ -d "$dst" ] && [ ! -L "$dst" ] || continue
        label=${dst##*/}
        case "$label" in 桌面|文稿|下载|'放入 macOS') continue ;; esac
        [ -e "$HOMEDIR/Desktop/$label" ] && continue
        if mount | grep -qF " on $dst ("; then continue; fi
        log "removing stale desktop mirror: $label"
        rm -rf -- "$dst" || failed=1
    done
    return "$failed"
}

# Folders created in the Files app at the mirror root are an upload path:
# adopt them into macOS ~/Desktop and immediately re-publish the hardlink mirror.
# The root is sticky/root-owned (see the chown below) so mobile can create new
# entries but cannot rename/remove managed entries (mappings and mirrors).
ADOPTED_COUNT=0
adopt_ipad_created_items() {
    local failed=0 dst name dest src label is_mapped n
    for dst in "$FPS/padmac"/*; do
        [ -e "$dst" ] || [ -L "$dst" ] || continue
        name=${dst##*/}
        case "$name" in .*) continue ;; esac
        [ "$name" = '放入 macOS' ] && continue
        is_mapped=0
        while IFS=$'\t' read -r src label; do
            [ "$label" = "$name" ] && { is_mapped=1; break; }
        done < <(mapping_entries)
        [ "$is_mapped" = 1 ] && continue
        if [ -e "$HOMEDIR/Desktop/$name" ] || [ -L "$HOMEDIR/Desktop/$name" ]; then
            continue  # mirror of an existing Desktop item
        fi
        if mount | grep -qF " on $dst ("; then continue; fi
        [ -d "$dst" ] && [ ! -L "$dst" ] || continue
        dest="$HOMEDIR/Desktop/$name"; n=2
        while [ -e "$dest" ] || [ -L "$dest" ]; do
            case "$name" in
                *.*) dest="$HOMEDIR/Desktop/${name%.*} ($n).${name##*.}" ;;
                *)   dest="$HOMEDIR/Desktop/$name ($n)" ;;
            esac
            n=$((n+1))
        done
        if mv -- "$dst" "$dest"; then
            if cp -al -- "$dest" "$dst"; then
                ADOPTED_COUNT=$((ADOPTED_COUNT + 1))
                log "adopted iPad-created folder to Desktop: $name"
            else
                log "could not re-publish adopted folder as mirror: $name"
                failed=1
            fi
        else
            log "could not adopt iPad-created folder to Desktop: $name"
            failed=1
        fi
    done
    return "$failed"
}

# Cheap state signature: top-level Desktop names and their metadata.  Used to
# avoid rebuilding the ~100k-entry hardlink mirrors on every 30-minute share.
desktop_mirror_signature() {
    local src
    for src in "$HOMEDIR/Desktop"/*; do
        [ -e "$src" ] || [ -L "$src" ] || continue
        [ -L "$src" ] && continue
        printf '%s|%s\n' "${src##*/}" "$(stat -c '%Y:%Z:%i' "$src" 2>/dev/null)"
    done | LC_ALL=C sort | cksum
}

if [ "$MODE" = status ]; then
    missing=0
    while IFS=$'\t' read -r src label; do
        dst="$FPS/padmac/$label"
        if mapping_is_read_only "$src" "$dst"; then
            printf 'mapped: %s -> %s\n' "$src" "$dst"
        else
            printf 'not-mapped: %s -> %s\n' "$src" "$dst"
            missing=1
        fi
    done < <(mapping_entries)
    # A local folder made by another app is not a live view.  Report it
    # instead of counting it as mapped (the writable inbox is intentional).
    for dst in "$FPS/padmac"/*; do
        [ -d "$dst" ] || continue
        label=${dst##*/}
        [ "$label" = '放入 macOS' ] && continue
        if ! mapping_entries | cut -f2 | grep -Fxq -- "$label"; then
            if [ -d "$HOMEDIR/Desktop/$label" ] && [ ! -L "$HOMEDIR/Desktop/$label" ] &&
               ! mount | grep -qF " on $dst ("; then
                printf 'desktop-mirror (hardlink snapshot): %s\n' "$dst"
            else
                printf 'local-only (not a mapping): %s\n' "$dst"
                missing=1
            fi
        fi
    done
    mirror_meta=$(stat -c '%u:%g:%a' "$FPS/padmac" 2>/dev/null)
    if [ "$mirror_meta" != '0:501:1775' ]; then
        printf 'unsafe mirror root ownership/mode: %s (expected 0:501:1775, sticky mobile-writable)\n' "${mirror_meta:-unknown}"
        missing=1
    fi
    exit "$missing"
fi

# Remove only this project's now-orphaned read-only mappings whose source
# top-level directory was deleted or renamed.  Healthy mappings and unrelated
# local folders are left alone.  This only touches mounts sourced directly
# beneath the verified macOS home.
cleanup_orphan_mappings() {
    local prefix dst label line expected
    prefix=$(realpath "$HOMEDIR" 2>/dev/null) || { log "cannot resolve macOS home"; return 1; }
    local result=0
    for dst in "$FPS/padmac"/*; do
        [ -d "$dst" ] && [ ! -L "$dst" ] || continue
        label=${dst##*/}
        [ "$label" = '放入 macOS' ] && continue
        expected=0
        while IFS=$'\t' read -r _ source_label; do
            if [ "$source_label" = "$label" ]; then expected=1; break; fi
        done < <(mapping_entries)
        [ "$expected" = 0 ] || continue
        line=$(mount | grep -F " on $dst (" | head -n1)
        case "$line" in
            "$prefix/"*" on $dst (bindfs,"*)
                log "removing stale mapping for a deleted source: $label"
                if "$B" -u "$dst" >/dev/null; then
                    rmdir "$dst" 2>/dev/null || { log "could not remove empty stale target: $dst"; result=1; }
                else
                    log "could not unmount stale mapping: $dst"
                    result=1
                fi
                ;;
            '') : ;;  # An ordinary local folder: retain it, report via status.
            *) log "leaving unrelated mount at $dst"; result=1 ;;
        esac
    done
    return "$result"
}

# Explicit maintenance only.  The existing helper's -u uses MNT_FORCE, so
# the routine job never invokes this: a read in progress may fail briefly.
# Unmount only a verified project-owned read-only mapping, then restore it.
if [ "$MODE" = refresh ]; then
    [ "$(id -u)" = 0 ] || { log "refresh requires root"; exit 1; }
    failed=0
    while IFS=$'\t' read -r src label; do
        dst="$FPS/padmac/$label"
        if [ -L "$dst" ]; then log "refusing symlinked target: $dst"; failed=1; continue; fi
        if mapping_is_read_only "$src" "$dst"; then
            "$B" -u "$dst" >/dev/null || { log "unmount failed for $label"; failed=1; continue; }
        elif mount | grep -qF " on $dst ("; then
            log "refusing unexpected mount at $dst"; failed=1; continue
        fi
        share_ro "$src" "$label" || failed=1
    done < <(mapping_entries)
    exit "$failed"
fi

if [ "$MODE" != share ] && [ "$MODE" != inbox ]; then
    echo "usage: $0 [share|inbox|status|refresh|plan]" >&2
    exit 64
fi

if [ "$MODE" = inbox ]; then
    [ -d "$INBOX" ] && [ ! -L "$INBOX" ] || { log "refusing missing or symlinked inbox"; exit 1; }
    # Called by the inbox job (WatchPaths). Never touch the inbox folder itself
    # here: changing its metadata re-triggers WatchPaths (a 3-second loop).
    # Move finished items into macOS ~/Downloads.  A same-device rename is
    # atomic; if the topology ever changes, never fall back to mv's
    # non-atomic cross-device copy/delete path.
    inbox_device=$(stat -c '%d' "$INBOX" 2>/dev/null)
    downloads_device=$(stat -c '%d' "$HOMEDIR/Downloads" 2>/dev/null)
    if [ -z "$inbox_device" ] || [ "$inbox_device" != "$downloads_device" ]; then
        log "inbox move paused: inbox and Downloads are not on the same device"
        exit 1
    fi
    # Compare names, sizes, mtimes, ctimes and file types recursively.  Unlike
    # du -sk, this notices same-sized writes and in-place metadata changes.
    inbox_signature() {
        find "$1" -print0 2>/dev/null | LC_ALL=C sort -z |
            xargs -0 stat -c '%n|%s|%Y|%Z|%f' 2>/dev/null | cksum
    }
    shopt -s nullglob dotglob
    items=("$INBOX"/*)
    [ ${#items[@]} -eq 0 ] && exit 0
    for item in "$INBOX"/*; do
        name=${item##*/}
        case "$name" in .DS_Store|.Trash*|.localized) continue ;; esac
        # Skip items the Files app or a provider is still writing.  The
        # periodic job retries if no later directory event arrives.
        s1=$(inbox_signature "$item"); sleep 2
        s2=$(inbox_signature "$item")
        [ -n "$s1" ] && [ "$s1" = "$s2" ] || continue
        dest="$HOMEDIR/Downloads/$name"; n=2
        while [ -e "$dest" ] || [ -L "$dest" ]; do
            case "$name" in
                *.*) dest="$HOMEDIR/Downloads/${name%.*} ($n).${name##*.}" ;;
                *)   dest="$HOMEDIR/Downloads/$name ($n)" ;;
            esac
            n=$((n+1))
        done
        if mv "$item" "$dest"; then
            if chmod -R u+rwX,go+rX "$dest"; then
                log "moved $name -> ${dest#$R}"
            else
                log "moved $name but permission update failed: $dest"
            fi
        else
            log "move failed: $name"
        fi
    done
    exit 0
fi

[ ! -L "$FPS/padmac" ] || { log "refusing symlinked Files mirror root"; exit 1; }
[ -d "$INBOX" ] || mkdir -p "$INBOX"
[ ! -L "$INBOX" ] || { log "refusing symlinked inbox"; exit 1; }
# The Files-app mirror root is also the reverse upload entry: new folders made
# here are adopted into macOS ~/Desktop by adopt_ipad_created_items() and then
# re-published as normal hardlink mirrors.  Group-writable + sticky lets mobile
# (FileProvider) create entries while preventing it from renaming/removing the
# root-owned managed mappings and mirrors.
chown root:mobile "$FPS/padmac" && chmod 1775 "$FPS/padmac" ||
    { log "cannot secure Files mirror root ownership/mode: $FPS/padmac"; exit 1; }
chown mobile:mobile "$INBOX" || { log "cannot set inbox ownership: $INBOX"; exit 1; }

# Keep the inbox job's WatchPaths in step with this device's Files storage path.
JOB=/var/jb/Library/LaunchDaemons/com.macpad.shared-inbox.plist
TMPJOB=$(mktemp)
cat > "$TMPJOB" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key><string>com.macpad.shared-inbox</string>
	<key>ProgramArguments</key><array>
		<string>/var/jb/bin/bash</string>
		<string>/var/jb/usr/macOS/bin/macws_shared_folders.sh</string>
		<string>inbox</string>
	</array>
	<key>WatchPaths</key><array><string>$INBOX</string></array>
	<key>ThrottleInterval</key><integer>3</integer>
	<key>StartInterval</key><integer>30</integer>
	<key>StandardOutPath</key><string>/var/mobile/Library/Logs/macpad-shared-folders.log</string>
	<key>StandardErrorPath</key><string>/var/mobile/Library/Logs/macpad-shared-folders.log</string>
</dict>
</plist>
PLIST
if ! cmp -s "$TMPJOB" "$JOB"; then
    launchctl unload "$JOB" 2>/dev/null
    cp "$TMPJOB" "$JOB" && chown root:wheel "$JOB" && chmod 644 "$JOB"
    launchctl load "$JOB" && log "inbox job loaded"
elif ! launchctl list com.macpad.shared-inbox >/dev/null 2>&1; then
    launchctl load "$JOB" && log "inbox job loaded"
fi
rm -f "$TMPJOB"

# Reflect every allowed top-level folder.  If one mapping fails, still try
# the others, and return failure after the photo index update.
share_home_stamp=$(stat -c '%Y:%Z' "$HOMEDIR" 2>/dev/null || true)
mapping_failed=0
adopt_ipad_created_items || mapping_failed=1
while IFS=$'\t' read -r src label; do
    share_ro "$src" "$label" || mapping_failed=1
done < <(mapping_entries)
cleanup_orphan_mappings || mapping_failed=1

# Rebuild the Desktop hardlink mirrors only when top-level Desktop state changed
# (or every 6 hours).  Folder adoption already makes its own mirror and records
# the resulting signature, so it does not trigger a full 10-minute rebuild.
desktop_sig=$(desktop_mirror_signature)
mirror_state=/var/jb/var/mobile/.macpad-desktop-mirror-state
if [ "$ADOPTED_COUNT" -gt 0 ]; then
    printf '%s\n' "$desktop_sig" > "$mirror_state"
fi
need_desktop_sync=0
previous_sig=$(cat "$mirror_state" 2>/dev/null || true)
[ "$previous_sig" = "$desktop_sig" ] || need_desktop_sync=1
state_mtime=$(stat -c %Y "$mirror_state" 2>/dev/null || echo 0)
now=$(date +%s)
[ $(( now - state_mtime )) -gt 21600 ] && need_desktop_sync=1
[ "${MACPAD_FORCE_DESKTOP_MIRROR_SYNC:-0}" = 1 ] && need_desktop_sync=1
for src in "$HOMEDIR/Desktop"/*; do
    [ -d "$src" ] && [ ! -L "$src" ] || continue
    [ -e "$FPS/padmac/${src##*/}" ] || need_desktop_sync=1
done
if [ "$need_desktop_sync" = 1 ]; then
    if sync_desktop_mirrors; then
        printf '%s\n' "$desktop_sig" > "$mirror_state"
    else
        mapping_failed=1
    fi
fi

# iPad photos for macOS image/video editors (read-only, nothing is copied).
# With iCloud Photos most originals live in PhotoData/CPLAssets as
# groupN/<UUID>.<ext>, not in DCIM. Mount both sources read-only under a hidden
# folder and build "~/Pictures/iPad 照片/YYYY-MM/<original name>" as relative
# symlinks from the iPad Photos database. Hidden-album assets are left out.
PICTURES="$HOMEDIR/Pictures"
SOURCES="$PICTURES/.iPad 照片原图"
PHOTOS="$PICTURES/iPad 照片"
# Migration from the 2026-12-11 layout (DCIM mounted directly on iPad 照片).
if mount | grep -qF " on $(realpath "$PHOTOS" 2>/dev/null) ("; then
    "$B" -u "$(realpath "$PHOTOS")" >/dev/null
fi
mkdir -p "$SOURCES/DCIM" "$SOURCES/CPLAssets" "$PHOTOS"
[ -d /var/mobile/Media/DCIM ] && "$B" -r /var/mobile/Media/DCIM "$SOURCES/DCIM"
[ -d /var/mobile/Media/PhotoData/CPLAssets ] &&
    "$B" -r /var/mobile/Media/PhotoData/CPLAssets "$SOURCES/CPLAssets"
python3 - "$PHOTOS" <<'PY'
import os, shutil, sqlite3, sys, tempfile, datetime
photos = sys.argv[1]
db = "/var/mobile/Media/PhotoData/Photos.sqlite"
stamp = os.path.join(photos, ".macpad-index-stamp")
try:
    current = "%d" % max(os.stat(db + ext).st_mtime_ns for ext in ("", "-wal") if os.path.exists(db + ext))
except OSError:
    sys.exit(0)
if os.path.exists(stamp) and open(stamp).read() == current:
    sys.exit(0)
work = tempfile.mkdtemp(prefix="macpad-photos-")
for ext in ("", "-wal", "-shm"):
    if os.path.exists(db + ext):
        shutil.copy(db + ext, os.path.join(work, "Photos.sqlite" + ext))
rows = sqlite3.connect(os.path.join(work, "Photos.sqlite")).execute(
    "select a.ZDIRECTORY, a.ZFILENAME, b.ZORIGINALFILENAME, a.ZDATECREATED "
    "from ZASSET a left join ZADDITIONALASSETATTRIBUTES b on b.ZASSET = a.Z_PK "
    "where a.ZTRASHEDSTATE = 0 and ifnull(a.ZHIDDEN, 0) = 0").fetchall()
staging = photos + ".building"
shutil.rmtree(staging, ignore_errors=True)
os.makedirs(staging)
epoch = datetime.datetime(2001, 1, 1)
count = 0
for directory, filename, original, created in rows:
    if not directory or not filename:
        continue
    if directory.startswith("DCIM/"):
        source = os.path.join("DCIM", directory[5:], filename)
    elif directory.startswith("PhotoData/CPLAssets/"):
        source = os.path.join("CPLAssets", directory[len("PhotoData/CPLAssets/"):], filename)
    else:
        continue
    if not os.path.exists(os.path.join("/var/mobile/Media", directory, filename)):
        continue
    when = epoch + datetime.timedelta(seconds=created or 0)
    month = when.strftime("%Y-%m")
    name = (original or filename).replace("/", "_")
    folder = os.path.join(staging, month)
    os.makedirs(folder, exist_ok=True)
    stem, ext = os.path.splitext(name)
    candidate, n = name, 2
    while os.path.lexists(os.path.join(folder, candidate)):
        candidate, n = "%s (%d)%s" % (stem, n, ext), n + 1
    # Relative to "iPad 照片/YYYY-MM/" so it resolves inside the macOS chroot.
    os.symlink(os.path.join("..", "..", ".iPad 照片原图", source), os.path.join(folder, candidate))
    count += 1
open(os.path.join(staging, ".macpad-index-stamp"), "w").write(current)
shutil.rmtree(photos, ignore_errors=True)
os.rename(staging, photos)
shutil.rmtree(work, ignore_errors=True)
print("photos index: %d items" % count)
PY
# A WatchPaths event that arrives while this invocation is still updating the
# photo index is not queued by launchd.  If the watched home directory changed
# meanwhile, run the same idempotent operation once more so a rapid rename or
# deletion cannot wait for the 30-minute interval.
if [ "${MACPAD_SHARED_RECHECKED:-0}" = 0 ] && [ -n "$share_home_stamp" ]; then
    share_home_stamp_after=$(stat -c '%Y:%Z' "$HOMEDIR" 2>/dev/null || true)
    if [ -n "$share_home_stamp_after" ] && [ "$share_home_stamp" != "$share_home_stamp_after" ]; then
        MACPAD_SHARED_RECHECKED=1 exec /var/jb/bin/bash "$0" "$MODE"
    fi
fi
exit "$mapping_failed"
