from pathlib import Path
import sys

base = Path(sys.argv[1]).resolve()
src = base / "macws_shared_folders.sh"
dstfile = base / "macws_shared_folders.padmac.sh"
s = src.read_text(encoding="utf-8")

# 1) Rename the Files-app mirror root from macPad to padmac. Case-sensitive:
# MACPAD_SHARED_* environment names and daemon labels stay unchanged.
count = s.count("macPad")
assert count >= 10, count
s = s.replace("macPad", "padmac")

anchor = "if [ \"$MODE\" = status ]; then\n"
assert s.count(anchor) == 1

sync_func = '''# FileProvider.LocalStorage cannot enumerate the bindfs mount points on this iPadOS.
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
        case "$label" in 桌面|文稿|下载|放入\\ macOS) continue ;; esac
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
        while IFS=$'\\t' read -r src label; do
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
        printf '%s|%s\\n' "${src##*/}" "$(stat -c '%Y:%Z:%i' "$src" 2>/dev/null)"
    done | LC_ALL=C sort | cksum
}

'''
s = s.replace(anchor, sync_func + anchor, 1)

old_call = "cleanup_orphan_mappings || mapping_failed=1\n"
assert s.count(old_call) == 1

old_share = '''mapping_failed=0
while IFS=$'\\t' read -r src label; do
    share_ro "$src" "$label" || mapping_failed=1
done < <(mapping_entries)
cleanup_orphan_mappings || mapping_failed=1
'''
assert s.count(old_share) == 1
new_share = '''mapping_failed=0
adopt_ipad_created_items || mapping_failed=1
while IFS=$'\\t' read -r src label; do
    share_ro "$src" "$label" || mapping_failed=1
done < <(mapping_entries)
cleanup_orphan_mappings || mapping_failed=1

# Rebuild the Desktop hardlink mirrors only when top-level Desktop state changed
# (or every 6 hours).  Folder adoption already makes its own mirror and records
# the resulting signature, so it does not trigger a full 10-minute rebuild.
desktop_sig=$(desktop_mirror_signature)
mirror_state=/var/jb/var/mobile/.macpad-desktop-mirror-state
if [ "$ADOPTED_COUNT" -gt 0 ]; then
    printf '%s\\n' "$desktop_sig" > "$mirror_state"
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
        printf '%s\\n' "$desktop_sig" > "$mirror_state"
    else
        mapping_failed=1
    fi
fi
'''
s = s.replace(old_share, new_share, 1)

old_status_branch = '''        if ! mapping_entries | cut -f2 | grep -Fxq -- "$label"; then
            printf 'local-only (not a mapping): %s\\n' "$dst"
            missing=1
        fi
'''
new_status_branch = '''        if ! mapping_entries | cut -f2 | grep -Fxq -- "$label"; then
            if [ -d "$HOMEDIR/Desktop/$label" ] && [ ! -L "$HOMEDIR/Desktop/$label" ] &&
               ! mount | grep -qF " on $dst ("; then
                printf 'desktop-mirror (hardlink snapshot): %s\\n' "$dst"
            else
                printf 'local-only (not a mapping): %s\\n' "$dst"
                missing=1
            fi
        fi
'''
assert s.count(old_status_branch) == 1
s = s.replace(old_status_branch, new_status_branch, 1)

old_meta = '''    mirror_meta=$(stat -c '%u:%g:%a' "$FPS/padmac" 2>/dev/null)
    if [ "$mirror_meta" != '0:0:755' ]; then
        printf 'unsafe mirror root ownership/mode: %s (expected 0:0:755)\\n' "${mirror_meta:-unknown}"
        missing=1
    fi
'''
new_meta = '''    mirror_meta=$(stat -c '%u:%g:%a' "$FPS/padmac" 2>/dev/null)
    if [ "$mirror_meta" != '0:501:1775' ]; then
        printf 'unsafe mirror root ownership/mode: %s (expected 0:501:1775, sticky mobile-writable)\\n' "${mirror_meta:-unknown}"
        missing=1
    fi
'''
assert s.count(old_meta) == 1
s = s.replace(old_meta, new_meta, 1)

old_root = '''# Keep the mirror namespace root-owned so a Files-app "New Folder" at this
# level cannot create a local, non-macOS folder beside the live mappings.
# The writable inbox leaf alone remains mobile-owned for File Provider writes;
# its contents are moved into macOS by the inbox branch above.
chown root:wheel "$FPS/padmac" && chmod 755 "$FPS/padmac" ||
    { log "cannot secure Files mirror root ownership: $FPS/padmac"; exit 1; }
'''
new_root = '''# The Files-app mirror root is also the reverse upload entry: new folders made
# here are adopted into macOS ~/Desktop by adopt_ipad_created_items() and then
# re-published as normal hardlink mirrors.  Group-writable + sticky lets mobile
# (FileProvider) create entries while preventing it from renaming/removing the
# root-owned managed mappings and mirrors.
chown root:mobile "$FPS/padmac" && chmod 1775 "$FPS/padmac" ||
    { log "cannot secure Files mirror root ownership/mode: $FPS/padmac"; exit 1; }
'''
assert s.count(old_root) == 1
s = s.replace(old_root, new_root, 1)

dstfile.write_text(s, encoding="utf-8", newline="\n")
print("wrote", dstfile, "chars", len(s), "macPad->padmac", count)
