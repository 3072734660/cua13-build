# padmac Settings / TCC runtime fixes (2026-12-22)

This directory records the device-side fixes made while bringing the macOS 13 (Ventura 13.4, 22F66)
DSH CUA native helper up on a jailbroken **iPad13,5 / iPadOS 16.3.1 (20D67)** running padmac.

The code in the parent repository is the macOS 13 Swift 6 backport. The files here are the
padmac runtime findings and small support programs used to make Settings and the Accessibility /
Screen Recording grants actually work on that device. They are not part of the normal macOS 14 build.

## Result (device-verified)

- **System Settings white screen fixed.** The ExtensionKit panes now load (15 extensions alive,
  Appearance content rendered). Required both the chroot `/private/var/mobile` traverse permissions
  (711) and the `/private/var/mnt/rootfs/System -> /System` vnode alias.
- **DSH CUA TCC permissions work.** After a normal helper start:

  ```json
  {"permissions": {"accessibility": true, "screenRecording": true}, "sessionLocked": false}
  ```

- A real `getState` on the Accessibility window returned **80 elements / 6322 tree chars**;
  `screenshot` returned a **127,919-byte PNG (1430×1250)**.
  Evidence: [cua_real_ax_state.json](evidence/cua_real_ax_state.json),
  [cua_real_ax_shot.png](evidence/cua_real_ax_shot.png).

**Follow-up (2026-12-23) — the two items from the 3d session's notes:** AppleScript's component now loads
after its two CDHashes were added to trustcache (`osascript -e 'return 1+1'` → 2; Finder scripting works),
and the CUA app-directed `pressKey`/`typeText` were verified to type into a real Finder search field.
`useSystemInput:true` (global `CGEventPost` HID tap) still does not deliver on padmac — use the default
app-directed path. Details: [docs/CUA_INPUT_AND_APPLESCRIPT_FIX_20261223.md](docs/CUA_INPUT_AND_APPLESCRIPT_FIX_20261223.md).

## What was needed for TCC

1. `com.apple.tccd.system` was not running. A `launchdchrootexec` LaunchDaemon wrapper starts the
   rootfs `tccd` in `system` mode (`/var/jb/usr/macOS/LaunchDaemons/com.apple.tccd.system.plist`).
2. padmac's responsibility subsystem returns errors for every query
   (`responsibility_get_pid_responsible_for_pid` = -1; tccd logs `#103 Policy not found` /
   `Failed to create attribution chain`). `responsibility_spawnattrs_setdisclaim` and the
   responsibility setters do not help on this iOS 16.3.1 kernel.
3. A small **arm64e** interpose shim loaded into a re-signed `tccd` copy supplies the missing
   responsible-process attribution **only for the DSH CUA helper** (audit-token pid →
   `proc_pidpath` → `DSH Computer Use.app/.../dsh-cua-native`). Other processes keep the previous
   failing path. Source: [src/tcc_resp_shim.c](src/tcc_resp_shim.c).
4. Two allow rows are in the macOS TCC database
   (`/Library/Application Support/com.apple.TCC/TCC.db` in the chroot) for
   `com.deepseek.harness.computer-use`:
   `kTCCServiceAccessibility` and `kTCCServiceScreenCapture`, `auth_value=2`.

The details, exact paths, hashes and reproduction steps are in
[docs/TCC_ACCESSIBILITY_FIX_20261222.md](docs/TCC_ACCESSIBILITY_FIX_20261222.md).
The earlier white-screen analysis is in
[docs/SETTINGS_WHITE_SCREEN_FIXED_20261222.md](docs/SETTINGS_WHITE_SCREEN_FIXED_20261222.md)
and the pre-fix TCC investigation (kept for the evidence chain) is in
[docs/SETTINGS_ACCESSIBILITY_BLOCKED_20261222.md](docs/SETTINGS_ACCESSIBILITY_BLOCKED_20261222.md).

## Contents

| Path | Use |
| --- | --- |
| [src/tcc_resp_shim.c](src/tcc_resp_shim.c) | final restricted arm64e responsibility shim |
| [src/tcc_disclaim_exec.c](src/tcc_disclaim_exec.c), [src/macws_ax_prompt.m](src/macws_ax_prompt.m) | rejected AB / diagnostic helpers kept for repro |
| [scripts/apply_settings_whitescreen_fix.sh](scripts/apply_settings_whitescreen_fix.sh) | idempotent permissions + vnode alias fix |
| [scripts/test_cua13_real_ax.py](scripts/test_cua13_real_ax.py) | protocol test: capabilities → getApp → listWindows → getState → screenshot |
| [scripts/test_cua13_getcaps.py](scripts/test_cua13_getcaps.py), [scripts/start_cua13_server.py](scripts/start_cua13_server.py) | helpers used by the test |

## Caveats

- **Not reboot-tested.** Persistent files live in the rootfs `/usr/local/lib` and the LaunchDaemon
  plist sits in `/var/jb/usr/macOS/LaunchDaemons` (the auto-scanned directory). The two tccd slice
  CDHashes and the shim CDHash were added with `jbctl trustcache add`; re-check after a reboot.
- The Settings `+` button itself still does not open its file selector. It is **not needed** for
  this fix: the grant was written to TCC.db and verified at the AX/screenshot operation layer.
- The shim deliberately only affects the DSH CUA helper. It is not a general TCC bypass.
- The reports in `docs/` were written on the device's Windows host and retain their original local
  paths for traceability.

## License

Repository-level license: [MITNC-1.0](../LICENSE) (MIT + NO CLAUDE; **source-available, not OSI
open source**). Third-party portions keep their original notices:
[MIT, Cua AI](../LICENSE.cua-driver) and [ISC, Lucide](../LICENSE.computer-use-icon);
see `upstream.json`.
