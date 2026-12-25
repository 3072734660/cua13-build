# padmac Settings / TCC runtime fixes (2026-12-22)

This directory records the device-side fixes made while bringing the macOS 13 (Ventura 13.4, 22F66)
DSH CUA native helper up on a jailbroken **iPad13,5 / iPadOS 16.3.1 (20D67)** running padmac.

The code in the parent repository is the macOS 13 Swift 6 backport. The files here are the
padmac runtime findings and small support programs used to make Settings and the Accessibility /
Screen Recording grants actually work on that device. They are not part of the normal macOS 14 build.

## Result (device-verified)

- **Keychain fixed (2026-12-25, round 88–98).** The last blocker was not a missing Aqua session:
  the native arm64e API test showed `AuthorizationCreate`=0 and `SecKeychainGetStatus`=0 with
  status `0x2` (locked/read-only). Unlocking the existing local login keychain with its documented
  local-only test password made `security add-generic-password` → **rc0**, `find -w` return the
  value, and `delete` → rc0. Its auto-lock settings were changed to `no-timeout`, and a root-only
  (`0600`) resident monitor (`com.macwsguide.keychain-unlock`, loaded by a small `macos_gui.sh`
  patch after securityd) now re-unlocks every 30 seconds. Verified under manual lock and after
  SIGKILLing only the macOS securityd (new PID appeared on demand, keychain still read/wrote,
  SpringBoard PID 84802 unchanged, uptime 15 days). Data Protection Keychain
  (`kSecUseDataProtectionKeychain`) still returns -25291 and is a separate legacy-API boundary.
  See [docs/KEYCHAIN_FIXED_UNLOCK_AUTOUNLOCK_20261225.md](docs/KEYCHAIN_FIXED_UNLOCK_AUTOUNLOCK_20261225.md).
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

**Additional 2026-12-23 device fixes:**

- **3d workspace — AMFI 0x20 fixed for all five extracted apps.** FreeCAD, OrcaSlicer,
  QGroundControl, Betaflight Configurator and OpenSCAD had been blocked because AMFI rejected
  their vendor dylibs. Running padmac's existing `sign_installed.sh <app>` (third-party-nonplatform
  profile: merged main-executable entitlements, empty ad-hoc dylib signatures, per-slice
  `jbctl trustcache add`) fixed all five; each opened its real window. See
  [docs/3D_WORKSPACE_AMFI_FIX_20261223.md](docs/3D_WORKSPACE_AMFI_FIX_20261223.md) and the
  `evidence/after_*.png` screenshots.
- **iPad Files ⇄ macOS Desktop — renamed `padmac`, all six folders, reverse new-folder upload.**
  FileProvider cannot enumerate the bindfs 桌面/文稿/下载 mounts, so the old implementation only
  had hardlink mirrors for three of the six Desktop folders. Added full hardlink mirrors for
  `3d/deepseek/llm/llm-tools/stellaros/stellaros-tools`, changed the mirror root to `padmac`,
  made the root `root:mobile 1775` so Files can create folders, and added adoption of new
  iPad-created folders into macOS `~/Desktop` (verified end-to-end). See
  [docs/FILES_MAPPING_PADMAC_FIX_20261223.md](docs/FILES_MAPPING_PADMAC_FIX_20261223.md) and
  `scripts/files_mapping/` (original script, generator and generated script).
- **OrcaSlicer first-run configuration wizard could not be closed.** The modal window had no
  close button because `firstguide.finish` was unset; `presets.machine` was `Default Printer`
  so the wizard was invoked on every launch. Added `firstguide.finish=true` (close button now
  appears) and terminated the stuck instance. Setting a machine name alone did not persist.
  See [docs/ORCASLICER_CONFIG_WIZARD_FIX_20261223.md](docs/ORCASLICER_CONFIG_WIZARD_FIX_20261223.md).
- **`run_bash.sh` default PATH dropped `/usr/local/bin`.** The `sudo`, `git`, `open`, clang and
  Python wrappers created on 2026-12-20 still existed, but a plain `run_bash.sh -c` call inherited
  the jailbreak PATH without `/usr/local/bin`. That made the stock `/usr/bin/sudo` fail in PAM and
  `/usr/bin/git` fail on `libxcrun`. Prepended `/usr/local/bin` after saving
  `/var/jb/usr/macOS/bin/run_bash.sh.pre-pathfix-20261223`; with the default invocation restored:
  `sudo -n id -u` → 0, `git 2.39.2`, `xcrun`, and `open -a Calculator` → rc 0 (Calculator appeared).
  See [docs/RUN_BASH_PATH_FIX_20261223.md](docs/RUN_BASH_PATH_FIX_20261223.md).
- **`diskmanagementd` partial: `diskutil list` returns data, but daemon then SIGTRAPs.**
  Added a launchdchrootexec job (`com.macwsguide.macos-diskmanagementd`, Mach service
  `com.apple.diskmanagementd`) after the baseline `diskutil list` failed with
  "Could not start up a DiskManagement session". `diskutil list` now returns rc 0, but
  diskmanagementd crashes after the reply in a `CFEqual` → libmachook
  `MacWSIORegistryEntrySearchCFProperty` → `MediaKit MKMediaCreateWithPath` stack; `hdiutil create`
  still fails with "设备未配置". Not a completed diskutil/hdiutil fix. See
  [docs/DISKMANAGEMENTD_PARTIAL_20261223.md](docs/DISKMANAGEMENTD_PARTIAL_20261223.md).
- **Spotlight partial: mds + mds_stores run, but indexing state is unknown.** Added
  `com.macwsguide.macos-mds` and `...-mds-index` wrappers. `mdutil -s` no longer says
  "Spotlight server is disabled", but reports unknown indexing state; `mdutil -i on`
  fails (-400 on `/`, invalid operation on `/private/var`) and no `.Spotlight-V100` is
  created. Also confirmed system_profiler runs but lists no data types. See
  [docs/SPOTLIGHT_MDS_PARTIAL_20261223.md](docs/SPOTLIGHT_MDS_PARTIAL_20261223.md).
- **Perl fixed with MacPorts Perl 5.34.** System Perl (5.30 and 5.34) cannot load its
  arm64e libperl; the MacPorts thin-arm64 build depends only on its own libperl and
  libSystem. Extracted to `/opt/local`, symlinked `/usr/local/bin/perl` →
  `/opt/local/bin/perl5.34`, signed 52 new bundles with `sign_installed.sh`. Verified
  default `perl` = v5.34.3, `1+1`→2, `JSON::PP`, `Digest::SHA`, `POSIX`, `B`. See
  [docs/PERL_MACPORTS_FIX_20261223.md](docs/PERL_MACPORTS_FIX_20261223.md).
- **Ruby fixed with MacPorts Ruby 3.3.** System Ruby 2.6.10 cannot load its arm64e
  stringio.bundle. Installed `ruby33-3.3.14_0+yjit.darwin_22.arm64` under `/opt/local`
  (only `./opt`; Perl files preserved), signed 98 new bundles, and symlinked
  `ruby/gem/bundle/erb/irb` in `/usr/local/bin`. Verified default `ruby` 3.3.14,
  stringio, JSON, RubyGems and gem 3.5.22. Optional openssl/zlib/psych/fiddle still need
  MacPorts libs; these were filled in round 21 (zlib 1.4.0, libyaml 0.2.5, libffi 3.6.0,
  openssl3 3.6.5_1), and all four extensions now load. See
  [docs/RUBY_MACPORTS_FIX_20261223.md](docs/RUBY_MACPORTS_FIX_20261223.md) and
  [docs/RUBY_OPTIONAL_EXTS_FIX_20261223.md](docs/RUBY_OPTIONAL_EXTS_FIX_20261223.md).
- **networksetup partial: created missing preferences.plist; listallhardwareports still crashes.**
  scutil --prefs now gives a minimal Version=1 preferences.plist (previously absent);
  `networksetup -getcomputername` → my-wjh-ipadpro rc 0, listallnetworkservices rc 0 (empty).
  `-listallhardwareports` SIGTRAPs in CFEqual (ESR: pointer authentication trap DA) through
  libmachook MacWSIORegistryEntrySearchCFProperty — the same stack as diskmanagementd's crash.
  A macOS configd wrapper was tried, crashed in CFMachPortCreate (iPadOS configd shares the same
  user/501 domain), and was removed. See
  [docs/NETWORKSETUP_PARTIAL_20261223.md](docs/NETWORKSETUP_PARTIAL_20261223.md).
  Follow-up round-23 disassembly corrected the crash to CFEqual +0x2FC (not entry), verified the
  hook's CFEqual call goes through an authenticated GOT stub, and recorded the failed lldb route:
  [docs/CFEQUAL_CRASH_DISASM_20261223.md](docs/CFEQUAL_CRASH_DISASM_20261223.md).
- **libmachook CFSTR PAC trap fixed — networksetup and diskutil info recovered.** Round 25
  extracted CoreFoundation from the dyld shared cache and confirmed the CFEqual+0x2FC brk was an
  autda failure on the libmachook CFSTR("IOMatchCategory") isa. The hook now compares
  `IOMatchCategory`/`IOAcceleratorES` via CFStringGetCString+strcmp and creates the translated
  CFString dynamically. Rebuilt both libmachook slices via `build_on_ios.sh --fast-force`.
  After: listallhardwareports, network service list, getinfo Wi-Fi and diskutil list/info all
  rc 0; detectnewhardware eventually wrote four services; hdiutil create still fails. See
  [docs/LIBCMACHOOK_CFSTR_FIX_20261223.md](docs/LIBCMACHOOK_CFSTR_FIX_20261223.md).
- **Post-fix regression (round 26).** Re-ran the full probe after the libmachook rebuild:
  Perl/Ruby, osascript 1+1/Finder, networksetup getinfo, diskutil/diskutil info remain good.
  Keychain add still hangs (orphan cleaned, new SIGABRT report); hdiutil create still
  "设备未配置"; dscl 70, Spotlight unknown state, system_profiler empty, say timeout,
  System Events -10810. See
  [docs/POST_CFSTR_FIX_REGRESSION_20261223.md](docs/POST_CFSTR_FIX_REGRESSION_20261223.md).
- **say / system_profiler follow-up (round 27).** `say` still hangs beyond 120s; it only writes a
  4096-byte AIFF header (audio bytes 0) and the orphan had to be killed. `system_profiler`'s
  reporter bundles are intact, but DYLD_PRINT shows none are loaded; its preferences do not
  explain it. See
  [docs/SAY_SYSTEM_PROFILER_FOLLOWUP_20261223.md](docs/SAY_SYSTEM_PROFILER_FOLLOWUP_20261223.md).
- **Spotlight post-fix retry (round 28).** Restarted both mds jobs with the new libmachook (new
  PIDs 69488/69491); mdutil is still unknown / -400 and no .Spotlight-V100 exists. The chroot
  mount layout is nonstandard: `/` is read-only disk1s1, `/private/var` is disk1s2, and
  `/System/Volumes/Data -> ../..` resolves back to `/`. `mdutil -s -a` enumerates no volumes. See
  [docs/SPOTLIGHT_POST_FIX_RETRY_20261223.md](docs/SPOTLIGHT_POST_FIX_RETRY_20261223.md).
- **hdiutil create diskimagesiod wrapper attempt (round 29, rolled back).** A
  `com.macwsguide.macos-diskimagesiod` launchdchrootexec wrapper loaded rc0 but exited -9
  immediately (`runs=13`, `last exit reason = OS_REASON_EXEC`). Signing its unchanged CDHash
  into trustcache and manual execution did not help; hdiutil create still fails "设备未配置".
  Wrapper unloaded/removed, binary sha unchanged. See
  [docs/HDIUTIL_DISKIMAGESIOD_ATTEMPT_20261223.md](docs/HDIUTIL_DISKIMAGESIOD_ATTEMPT_20261223.md).
- **dscl / opendirectoryd abort analysis (round 30, wrapper rolled back).** A
  launchdchrootexec wrapper for opendirectoryd loaded then SIGABRT'd. Crash lands in
  `_update_nodeconfig_from_config` at `_abort` after an os_log path; an os_log test shows
  error logging is enabled (1), so this is a fatal nodeconfig validation failure. OpenDirectory
  config dirs partially exist; exact missing condition still unknown. dscl stays rc70. See
  [docs/OPENDIRECTORYD_ABORT_ANALYSIS_20261223.md](docs/OPENDIRECTORYD_ABORT_ANALYSIS_20261223.md).
- **System Events direct-launch investigation (round 31).** The app exists and
  lsregister -f registers it, but LS `open` fails on RunningBoard attribute
  "Could not find attribute name in domain plist" (-10810). Launching its binary directly
  creates a live UIElement PID 74010 (lsappinfo sees it; sample shows normal main runloop),
  but osascript then reports -600 "not running" by name, bundle id and localized name.
  After killing it, osascript returns to -10810. See
  [docs/SYSTEM_EVENTS_DIRECT_LAUNCH_20261223.md](docs/SYSTEM_EVENTS_DIRECT_LAUNCH_20261223.md).
- **System Events connects but process queries fail (round 32).** After launch,
  `get name` → System Events and `get version` → 1.3.6 work, so AppleEvent transport is fine.
  All process collection queries (count processes, exists process “Finder”, every application
  process) still return -600. Launching via the `open -a` hostd wrapper started PID 75072
  (no window, UIElement) with the same -600 result. JXA cannot load its component. See
  [docs/SYSTEM_EVENTS_PROCESS_QUERIES_20261223.md](docs/SYSTEM_EVENTS_PROCESS_QUERIES_20261223.md).
- **System Events process internals probe (round 33).** Its arm64e imports are the old
  Process Manager APIs (GetProcessForPID/CopyProcessName/SameProcess), LSCopyApplicationArray,
  NSRunningApplication and AXIsProcessTrusted. `launchctl asuser` is not permitted in this
  environment (`Failed to get user context: Operation not permitted`), and gui domain/procinfo
  produced no output, so the Aqua-session theory remains unverified. Process queries still
  -600. See
  [docs/SYSTEM_EVENTS_PROCESS_INTERNALS_20261223.md](docs/SYSTEM_EVENTS_PROCESS_INTERNALS_20261223.md).
- **Keychain write still hangs and aborts securityd.** Default/list keychains read normally, but
  `security add-generic-password` blocks (an orphan security client was left behind until killed
  by PID) and two securityd crashes show main-thread SIGABRT through `_dispatch_once_callout`.
  A timeout on the outer `sudo run_bash` does not kill the chroot child. See
  [docs/KEYCHAIN_WRITE_HANG_20261223.md](docs/KEYCHAIN_WRITE_HANG_20261223.md).
- **DSH stellaros follow-up: CMake installed and real builds work (2026-12-25).** The iPad
  DSH session `session-9998a02c…` recorded `bash: cmake: command not found`. Installed the
  Kitware CMake 3.31.6 universal2 wheel under `/opt/local/libexec/cmake-3.31.6`, symlinked
  `cmake/ctest/cpack/ccmake` into `/usr/local/bin`, re-signed the three tools AMFI killed
  (`ctest`, `cpack`, `ccmake`), and fixed the pre-existing broken compiler/archiver defaults
  with `/usr/local/bin/cc`, `c++` (CLT clang + SDKROOT) and signed LLVM `ar`/`ranlib`.
  A real `cmake -G Ninja` executable project and a static-library project both configure,
  compile, link and run. See
  [docs/CMAKE_3_31_INSTALL_20261225.md](docs/CMAKE_3_31_INSTALL_20261225.md).
- **DSH llm follow-up: MLX loads and CPU compute works (2026-12-25).** The llm session
  `session-e3ee4070…` ended with MLX 0.29.3 SIGBUS/code-signature failures. Missing
  trustcache entries caused the `r--` (no-execute) `__TEXT` crash at
  `_GLOBAL__sub_I_fft.cpp`; adding the two CDHashes fixed import, then a 13.4 macOS gate
  patch let it reach Metal. The official wheel's Metal kernels still fail with
  `Target OS is incompatible` on padmac 13.4. Installed and verified a CMake-built
  **CPU-only MLX 0.29.3** (`MLX_BUILD_METAL=OFF`), made it the default `mlxlib` and
  added a venv `.pth`: float32/float16 matmul, exp/sum/linalg.norm, `mlx.nn.Linear`
  and `nn.value_and_grad` all pass. See
  [docs/MLX_LOAD_CPU_ONLY_20261225.md](docs/MLX_LOAD_CPU_ONLY_20261225.md).
- **Keychain/securityd crash fixed: csparser.bundle was not in trustcache (2026-12-25).**
  `securityd+0x45008` was traced to `bl _abort` inside the initializer that compiles five
  SecRequirements. A standalone arm64e C test of `SecRequirementCreateWithString("anchor apple")`
  returned -50 until the Security.framework `csparser.bundle` CDHashes
  (`6d6f72d8…`, `982017eb…`) were added to trustcache; then it returned 0. Keychain add no
  longer hangs or SIGABRTs securityd (same PID, no new .ips), but now returns rc152
  "Unable to obtain authorization for this operation." and rc206 for keychain settings/create.
  Keychain writes are therefore still open, at the authorization layer rather than the old
  crash/hang. No persistent file was changed; the trustcache entries are lost on reboot. See
  [docs/SECURITYD_CSPARSER_TRUSTCACHE_20261225.md](docs/SECURITYD_CSPARSER_TRUSTCACHE_20261225.md).
- **Keychain follow-up: exact error is -60008 errAuthorizationInternal; GUI session injection not
  available.** Native arm64e API test: `SecKeychainOpen`→0, `GetStatus/CopySettings/Unlock`→-50,
  `SecKeychainAddGenericPassword`→**-60008 errAuthorizationInternal**, `Find`→-25300. That maps
  to the macOS “no Aqua security session” class of failure. Host launchctl reports iOS has no
  user domains; `asuser`/`bsexec` return rc45, chroot macOS launchctl asuser gives EPERM, and
  bsexec gives SIGTRAP. No persistent change this round; Keychain write remains at the
  authorization layer. See
  [docs/KEYCHAIN_AUTHORIZATION_SESSION_20261225.md](docs/KEYCHAIN_AUTHORIZATION_SESSION_20261225.md).
- **system_profiler fixed: 52 reporter bundles were missing from trustcache (2026-12-25).**
  The main binary and reporters are x86_64+arm64e; sample reporter CDHashes were absent from
  trustcache, so `dlopen` was rejected and `-listDataTypes` stayed a 22-byte header. Added the
  **112 unique CDHashes** of all 56 `Contents/MacOS` executables (including XPC services):
  `jbctl trustcache add` success 112 / fail 0. After: `-listDataTypes` rc0, 1082 bytes,
  52 datatypes; `SPHardwareDataType` returned real Hardware Overview (417 bytes), and
  `SPSoftwareDataType` returned macOS 13.4 (22F66)/Darwin 22.3.0 (371 bytes). No files were
  changed; trustcache is lost on reboot and must be re-applied from the saved 112-hash list.
  See
  [docs/SYSTEM_PROFILER_TRUSTCACHE_FIX_20261225.md](docs/SYSTEM_PROFILER_TRUSTCACHE_FIX_20261225.md).
- **dscl/opendirectoryd: module trustcache fixes fatal nodeconfig abort; next blocker is kauth
  SIGSYS (2026-12-25).** With `OS_ACTIVITY_DT_MODE=YES`, stderr showed the real cause of the
  old abort: `SystemCache.bundle`/`PlistFile.bundle` dlopen failed, then `No modules for
  Local.plist - aborting`. Trustcache of 15 OpenDirectory module bundles (30 unique CDHash,
  all add rc0) lets opendirectoryd load modules and pass the old abort, but it then gets
  `SIGSYS` (rc140) at `__identitysvc` from `SystemCache`'s kauth listener. `OD_DEBUG_MODE=1`
  did not switch it to debug services. dscl still rc70; no persistent change. See
  [docs/OPENDIRECTORYD_MODULE_TRUST_SIGSYS_20261225.md](docs/OPENDIRECTORYD_MODULE_TRUST_SIGSYS_20261225.md).
- **dscl and dscacheutil fixed: arm64e `__identitysvc` interpose + launchd wrapper (2026-12-25).**
  Direct opendirectoryd after the module trust fix survived only after a DYLD
  `__identitysvc` interpose shim parks SystemCache's unsupported kauth worker thread.
  A temporary LaunchDaemon wrapper with the original 7 MachServices (target `/bin/bash` →
  shim launcher → `exec /usr/libexec/opendirectoryd`) gave PID 13502 and working dscl; the
  persistent v4 install uses `/opt/local/libexec/macws-od/` and clean environment with PID 13943.
  Verified: `dscl . -list /Users` rc0 117 lines, `/Groups` rc0 145 lines,
  `dscl . -read /Users/root ...` rc0, `dscacheutil -q user` rc0 936 lines. No system binary or
  original plist was changed. Trustcache is volatile and the shim worker is parked (not full
  kauth semantics); see
  [docs/OPENDIRECTORYD_SHIM_FIX_20261225.md](docs/OPENDIRECTORYD_SHIM_FIX_20261225.md).
- **Spotlight round-57 retry: reloaded mds crashes SIGTRAP at startup; reverted to disabled.**
  After all prior trustcache/OpenDirectory fixes, mds and mds_stores jobs were unloaded and
  `mdutil -s /` reported `Spotlight server is disabled.` Reloading the old wrappers started
  mds_stores (PID 14617) but `mds` exited -5 repeatedly (new `mds-2026-12-25-*.ips`):
  EXC_BREAKPOINT/SIGTRAP at `mds+0x39dfc` → `SpotlightServerKit mds_dispatch_nocopy_wrapper` →
  `-[MDSObject startupOnMain:group:]`. This is an mds startup assert, not a dlopen/trustcache
  error; no importer trust was attempted. Both wrappers were unloaded again, restoring the
  disabled baseline and leaving no mds processes. No persistent file changed. See
  [docs/SPOTLIGHT_MDS_CRASH_RELOAD_20261225.md](docs/SPOTLIGHT_MDS_CRASH_RELOAD_20261225.md).
- **round-58 recheck: dscl fix does not revive Keychain/hdiutil; diskutil list is currently
  rc1 again.** After dscl/dscacheutil were fixed, Keychain add is still rc152/-60008 and
  hdiutil create is still rc1 `Device not configured`. Unexpectedly `diskutil list` was found
  returning rc1 "unable to use the DiskManagement framework" because the previously used
  diskmanagementd/diskarbitrationd wrapper jobs were not loaded. Reloading them (old plists)
  gave running PIDs but only moved the error to "Could not start up a DiskManagement session";
  no new crash reports. Both were unloaded to restore the start-of-round state. Earlier
  rc0 round-31 result is not reproducible in the current boot state; not yet root-caused.
  dscl/opendirectoryd (PID 13943) remained healthy. See
  [docs/DISKUTIL_HDIUTIL_KEYCHAIN_RECHECK_20261225.md](docs/DISKUTIL_HDIUTIL_KEYCHAIN_RECHECK_20261225.md).
- **say round-59 root-cause narrowing: macOS TTS plugins rejected for incompatible arch, plus
  missing AudioComponentRegistrar.** With subprocess timeout reliably killing say, stderr shows
  `missing compatible architecture (have 'x86_64,arm64e', need '')` for Maui/Siri TTS bundles
  and AXSpeechImplementation, even with `arch -arm64e` forced. No code-signature errors, so not
  a trustcache issue; MacinTalk never loads. Then `AXTTSCommon Error: Unable to speak. No speech
  service` and `com.apple.audio.AudioComponentRegistrar` lookup fails with no such process.
  say still times out with a 4096B header-only AIFF; no persistent change. See
  [docs/SAY_TTS_PLUGIN_ARCH_20261225.md](docs/SAY_TTS_PLUGIN_ARCH_20261225.md).
- **say round-60: run_bash actually selects arm64e; legacy voices fast-fail TTSAQ -50; adding
  AudioComponentRegistrar wrapper did not help and was removed.** A universal C helper showed
  cpusubtype 0x80000002 under run_bash (venv Python itself is arm64-only), so say was already
  arm64e. Legacy voices Fred/Albert return rc0 in ~0.6s but still yield 4096B AIFF with
  `audio bytes: 0`; stderr: TTSAQ failed to start err -50 ×3, same missing-arch plugin errors.
  The macOS AudioComponentRegistrar executable exists; trusting its two CDHashes and running a
  temporary wrapper gave a live process but say still saw Mach lookup No such process and
  TTSAQ -50. Wrapper unloaded/removed; only its two trustcache hashes remain this boot.
  See [docs/SAY_ARCH_AND_AUDIO_REGISTRAR_20261225.md](docs/SAY_ARCH_AND_AUDIO_REGISTRAR_20261225.md).
- **Keychain round-61: creating a dedicated keychain / fixing search list / -A all fail.**
  The default `/Users/root/Library/Keychains/login.keychain-db` exists (20,460 B) and HOME is
  `/private/var/root`, but `security list-keychains` and `security create-keychain -p ...`
  both fail with "parameters ... not valid" (rc206), and `add-generic-password -A` with an
  explicit keychain still fails rc152 authorization. Setting search list/default keychain
  also returns SecKeychainSetSearchList/SetDefault invalid. So no headless dedicated-keychain
  workaround; no files changed. See
  [docs/KEYCHAIN_CREATE_AND_SEARCHLIST_20261225.md](docs/KEYCHAIN_CREATE_AND_SEARCHLIST_20261225.md).
- **say round-62: AudioComponentRegistrar agent mode + original label still not visible to
  say; wrapper removed.** With original label `com.apple.audio.AudioComponentRegistrar`, no
  `-daemon`, and MachServices main+Prefs, launchd showed PID19663 state=running. But Fred
  stderr was byte-for-byte the same as round60 (84,950 B): AudioComponentRegistrar lookup
  No such process ×2, TTSAQ err -50 ×3, 4096B AIFF. Unloaded and removed the plist; dscl still
  117 lines / opendirectoryd PID 13943. See
  [docs/SAY_AUDIO_REGISTRAR_AGENT_ATTEMPT_20261225.md](docs/SAY_AUDIO_REGISTRAR_AGENT_ATTEMPT_20261225.md).
- **Spotlight round-63 breakthrough: mds SIGTRAP was missing DiskArbitration; mds is now
  stable, mdutil still -400.** One-shot debug mds with OS_ACTIVITY caught
  `-[MDSVolumeManager setUpDiskArb] ... MDSVolumeManager.m:1459 failed assertion -- Expected
  to be able to init DiskArb`. Loading the existing diskarbitrationd wrapper (PID 20285) let
  mds 20596 and mds_stores 20636 stay alive (0.0% CPU, <1 min), no more -5 crash. `mdutil -s /`
  moved from "Spotlight server is disabled" to `Error: unknown indexing state.`; `mdutil -i on
  /` still -400 and no `.Spotlight-V100`. Thus Spotlight daemon restored but volume indexing
  still blocked. See
  [docs/SPOTLIGHT_DISKARB_MDS_RESTORED_20261225.md](docs/SPOTLIGHT_DISKARB_MDS_RESTORED_20261225.md).
- **diskutil round-64: with diskarb+mds stable, diskmanagementd runs with an endpoint but
  diskutil still reports Server not available.** Reloading the existing diskmanagementd
  wrapper gave PID21138, state=running, endpoint port 0xa9d77; but `diskutil list` rc1
  "Could not start up a DiskManagement session", and OS_ACTIVITY debug showed
  `[framework] Server not available`. The daemon was unloaded again; diskarb/mds/mds_stores/
  opendirectoryd remain running. See
  [docs/DISKUTIL_DISKMANAGEMENT_SESSION_20261225.md](docs/DISKUTIL_DISKMANAGEMENT_SESSION_20261225.md).
- **diskutil round-65: diskmanagementd uses bootstrap_check_in; debug run showed no failure
  message.** Strings show `com.apple.diskmanagementd` and the message
  `bootstrap_check_in did not provide a service port for diskmanagementd`. A one-shot
  OS_ACTIVITY debug diskmanagementd (PID21590) produced only the 2-line launchdchrootexec
  stderr with no bootstrap error; mds/diskarb stayed running. Job unloaded and original plist
  restored. Client still gets `[framework] Server not available`. See
  [docs/DISKMANAGEMENTD_BOOTSTRAP_CHECKIN_20261225.md](docs/DISKMANAGEMENTD_BOOTSTRAP_CHECKIN_20261225.md).
- **diskutil round-66: domain warning also applies to working opendirectoryd; DiskManagement
  framework binary unreadable on disk (likely dyld shared cache).** The installed
  diskmanagementd wrapper has the correct `com.apple.diskmanagementd` MachService, and
  `launchctl print` shows opendirectoryd also in user/501, so user/foreground is not the
  differentiator. `/System/Library/PrivateFrameworks/DiskManagement.framework/DiskManagement`
  symlink opens with FileNotFoundError (host find sees entry), so the framework is likely
  cache-backed and its client service names cannot be scanned from disk. State unchanged:
  diskarb/mds/mds_stores/opendirectoryd running, diskmanagementd unloaded. See
  [docs/DISKMANAGEMENT_FRAMEWORK_CACHE_AND_DOMAIN_20261225.md](docs/DISKMANAGEMENT_FRAMEWORK_CACHE_AND_DOMAIN_20261225.md).
- **round-67 warning: custom daemon jobs unexpectedly disappeared without reboot; restored.**
  After a `cc` attempt failed with MACWS-JIT authorization assertion (rc134), launchctl/ps
  showed all custom opendirectoryd/diskarb/mds/mds_stores jobs gone while uptime (15d),
  SpringBoard PID 84802 and securityd PID 6640 were unchanged and trustcache still contained
  the shim hash. Reloading the existing plists restored opendirectoryd 23418, diskarb 23655,
  mds 23723, mds_stores 23743; dscl returns rc0 117 lines; mdutil still unknown. Cause of the
  disappearance is unknown (watchdog PID 22145 observed). Do not assume loaded state persists.
  See [docs/ROUND67_CUSTOM_DAEMONS_DISAPPEARED_RESTORED_20261225.md](docs/ROUND67_CUSTOM_DAEMONS_DISAPPEARED_RESTORED_20261225.md).
- **diskutil round-68: ctypes bootstrap_look_up succeeds for `com.apple.diskmanagementd`.**
  Using `task_get_special_port(task_self, TASK_BOOTSTRAP_PORT=4)` (bp2055) and liblaunch's
  `bootstrap_look_up`: opendirectoryd libinfo kr0/port2563, **diskmanagementd kr0/port5635**,
  mds.xpcs kr0, AudioComponentRegistrar (not loaded) kr1102. So `Server not available` is not
  a missing Mach service lookup; it happens after lookup (XPC handshake/another server).
  diskmanagementd was unloaded after the test; four daemons unchanged. See
  [docs/DISKMANAGEMENT_BOOTSTRAP_LOOKUP_SUCCESS_20261225.md](docs/DISKMANAGEMENT_BOOTSTRAP_LOOKUP_SUCCESS_20261225.md).
- **hdiutil round-69: retry diskimagesiod wrapper with diskarb stable still exits -9; create
  still Device not configured.** Old round43 wrapper loaded rc0 then immediately status -9
  crash-loop; `hdiutil create -size 5m` still rc1 Device not configured and no dmg. Rolled
  back via round43_rollback (wrapper plist removed, binary hash unchanged). Four base daemons
  stayed running. See
  [docs/HDIUTIL_DISKIMAGESIOD_RETRY_20261225.md](docs/HDIUTIL_DISKIMAGESIOD_RETRY_20261225.md).
- **Spotlight round-70: manually creating empty /.Spotlight-V100 does not help mdutil.**
  With mds running, mkdir of empty root `.Spotlight-V100` (root:wheel 700) still gave
  `unknown indexing state.` and `mdutil -i on /` -400; directory stayed empty and was
  removed again (rmdir rc0). So the missing store dir is not the cause; volume recognition
  in mds remains the blocker. Four daemons still running. See
  [docs/SPOTLIGHT_MDUTIL_MANUAL_STORE_DIR_20261225.md](docs/SPOTLIGHT_MDUTIL_MANUAL_STORE_DIR_20261225.md).
- **Round-53 consolidated status of remaining gaps:** Keychain still blocked on missing
  Aqua/security session (-60008); Spotlight mds restored but volume state unknown/-400;
  diskutil DiskManagement client `Server not available` after successful bootstrap lookup;
  hdiutil/diskimagesiod -9; say TTSPlugins arch mismatch + TTSAQ -50; System Events process
  -600. See
  [docs/REMAINING_GAPS_ROUND53_20261225.md](docs/REMAINING_GAPS_ROUND53_20261225.md).
- **diskutil FIXED (round 74): diskmanagementd must use the original label
  `com.apple.diskmanagementd`.** A wrapper with the old custom label ran and was lookup-able
  but diskutil still failed Server not available. Relabeling the same wrapper to the original
  Apple label made `diskutil list` rc0 (19 lines, real disk0/disk1/APFS volumes) and
  `diskutil info disk0` rc0 (APPLE SSD AP1024Q). Installed KeepAlive plist at
  `/var/jb/usr/macOS/LaunchDaemons/com.apple.diskmanagementd.plist`, PID29165; system
  `com.apple.diskarbitrationd` PID29031 also came up. hdiutil create still rc1 Device not
  configured; original-label diskimagesiod still -9 and was rolled back. See
  [docs/DISKUTIL_FIXED_ORIGINAL_LABEL_20261225.md](docs/DISKUTIL_FIXED_ORIGINAL_LABEL_20261225.md).
- **say round-78: original label + -daemon AudioComponentRegistrar also fails.** Before the
  test, a `com.apple.macosbooter.audio.AudioComponentRegistrar` PID25472 (-daemon) had appeared
  without us loading it. Loading an original-label `com.apple.audio.AudioComponentRegistrar`
  -daemon wrapper added PID30389; Fred/Albert still gave 4096B AIFF and missing_arch 20.
  Our wrapper was unloaded/removed, leaving PID25472; say is still unfixed. See
  [docs/SAY_ORIGINAL_LABEL_DAEMON_RETRY_20261225.md](docs/SAY_ORIGINAL_LABEL_DAEMON_RETRY_20261225.md).
- **Round-63 FINAL STATUS:** diskutil list/info now verified rc0 (19-line list) and upstream
  daemons stable; Keychain, Spotlight indexing (mdutil unknown/-400), hdiutil create
  (diskimagesiod -9), say/audio, System Events process -600, and networksetup detect remain
  unresolved. See
  [docs/FINAL_STATUS_ROUND63_20261225.md](docs/FINAL_STATUS_ROUND63_20261225.md) for the
  final verified snapshot and root-cause pointers.
- **Round-71 regression smoke: fixed core items still work; unresolved list unchanged.**
  dscl 117 users, dscacheutil 936 lines, system_profiler 417B, networksetup 23 lines,
  osascript=2, MLX 0.29.3 CPU; default `perl` (/usr/local/bin/perl) and `ruby` work incl.
  JSON::PP/StringIO. Using old `/usr/bin/perl` fails as before (not regression). One transient
  `MACWS-JIT authorization failed` abort in `wc` cleared on retry; a new
  `com.macwsguide.macos-locationd` PID26001 appeared without us loading it and load average
  was 9–11. mdutil still unknown, diskutil list rc1. See
  [docs/FINAL_SMOKE_ROUND71_20261225.md](docs/FINAL_SMOKE_ROUND71_20261225.md).
- **System Events round-72 retry after dscl/DiskArb/mds fixes: process queries still -600.**
  Manually launched System Events PID27943 stayed alive; name and version returned rc0, but
  `count processes`, `exists process "Finder"`, `get name of every process` all still returned
  -600. No residual process; no persistent change. See
  [docs/SYSTEM_EVENTS_RETRY_AFTER_DS_FIX_20261225.md](docs/SYSTEM_EVENTS_RETRY_AFTER_DS_FIX_20261225.md).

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
| [scripts/files_mapping/](scripts/files_mapping) | original `macws_shared_folders.sh`, `build_padmac_script.py`, final `macws_shared_folders.padmac.sh` (padmac rename + six mirrors + reverse upload) |
| [scripts/run_bash/](scripts/run_bash) | `run_bash.sh` before/after PATH fix (`before-pathfix-20261223` / `after-pathfix-20261223`) |
| [scripts/diskmanagementd/](scripts/diskmanagementd) | partial macOS `diskmanagementd` wrapper plist |
| [scripts/mds/](scripts/mds) | partial macOS mds / mds_stores wrappers for Spotlight |
| [scripts/perl/](scripts/perl) | MacPorts Perl 5.34 install, symlink, sign and verification scripts |
| [scripts/ruby/](scripts/ruby) | MacPorts Ruby 3.3 install, dependency scan, sign and verification scripts |
| [scripts/network/](scripts/network) | round-22 networksetup/scutil/configd investigation scripts (configd candidate rolled back) |
| [scripts/libmachook/](scripts/libmachook) | round-23 CFEqual crash disassembly + round-25 fix/rebuild scripts |
| [scripts/keychain/](scripts/keychain) | round-24 Keychain write test/cleanup scripts |
| [docs/3D_WORKSPACE_AMFI_FIX_20261223.md](docs/3D_WORKSPACE_AMFI_FIX_20261223.md) | AMFI 0x20 fix for the 3d workspace's five apps |
| [docs/FILES_MAPPING_PADMAC_FIX_20261223.md](docs/FILES_MAPPING_PADMAC_FIX_20261223.md) | Files ⇄ Desktop mapping, padmac rename, reverse folder upload |
| [docs/ORCASLICER_CONFIG_WIZARD_FIX_20261223.md](docs/ORCASLICER_CONFIG_WIZARD_FIX_20261223.md) | blank/uncloseable OrcaSlicer configuration wizard |
| [docs/RUN_BASH_PATH_FIX_20261223.md](docs/RUN_BASH_PATH_FIX_20261223.md) | default `run_bash.sh` PATH missing `/usr/local/bin` (sudo/git/open) |
| [docs/DISKMANAGEMENTD_PARTIAL_20261223.md](docs/DISKMANAGEMENTD_PARTIAL_20261223.md) | partial `diskutil list` recovery; daemon SIGTRAP and hdiutil gap remain |
| [docs/SPOTLIGHT_MDS_PARTIAL_20261223.md](docs/SPOTLIGHT_MDS_PARTIAL_20261223.md) | Spotlights mds services now run; indexing still unknown |
| [docs/PERL_MACPORTS_FIX_20261223.md](docs/PERL_MACPORTS_FIX_20261223.md) | system Perl arm64e load failure → working MacPorts Perl 5.34 |
| [docs/RUBY_MACPORTS_FIX_20261223.md](docs/RUBY_MACPORTS_FIX_20261223.md) | system Ruby arm64e stringio failure → working MacPorts Ruby 3.3 |
| [docs/RUBY_OPTIONAL_EXTS_FIX_20261223.md](docs/RUBY_OPTIONAL_EXTS_FIX_20261223.md) | MacPorts libs completing Ruby openssl/zlib/psych/fiddle |
| [docs/NETWORKSETUP_PARTIAL_20261223.md](docs/NETWORKSETUP_PARTIAL_20261223.md) | minimal preferences; networksetup partial; shared libmachook CFEqual PAC trap |
| [docs/CFEQUAL_CRASH_DISASM_20261223.md](docs/CFEQUAL_CRASH_DISASM_20261223.md) | round-23 instruction-level follow-up on the CFEqual PAC trap |
| [docs/LIBCMACHOOK_CFSTR_FIX_20261223.md](docs/LIBCMACHOOK_CFSTR_FIX_20261223.md) | round-25 CFSTR/CFEqual PAC trap fix and rebuilt libmachook; networksetup/diskutil recovery |
| [docs/POST_CFSTR_FIX_REGRESSION_20261223.md](docs/POST_CFSTR_FIX_REGRESSION_20261223.md) | round-26 post-fix full compatibility regression and remaining failures |
| [docs/SAY_SYSTEM_PROFILER_FOLLOWUP_20261223.md](docs/SAY_SYSTEM_PROFILER_FOLLOWUP_20261223.md) | round-27 say timeout and system_profiler reporter investigation |
| [docs/SPOTLIGHT_POST_FIX_RETRY_20261223.md](docs/SPOTLIGHT_POST_FIX_RETRY_20261223.md) | round-28 mds restart retry and nonstandard Data volume layout finding |
| [docs/HDIUTIL_DISKIMAGESIOD_ATTEMPT_20261223.md](docs/HDIUTIL_DISKIMAGESIOD_ATTEMPT_20261223.md) | round-29 diskimagesiod wrapper attempt, OS_REASON_EXEC and rollback |
| [docs/OPENDIRECTORYD_ABORT_ANALYSIS_20261223.md](docs/OPENDIRECTORYD_ABORT_ANALYSIS_20261223.md) | round-30 opendirectoryd SIGABRT stack and nodeconfig fatal-path analysis |
| [docs/SYSTEM_EVENTS_DIRECT_LAUNCH_20261223.md](docs/SYSTEM_EVENTS_DIRECT_LAUNCH_20261223.md) | round-31 System Events lsregister/direct launch and -600 investigation |
| [docs/SYSTEM_EVENTS_PROCESS_QUERIES_20261223.md](docs/SYSTEM_EVENTS_PROCESS_QUERIES_20261223.md) | round-32 System Events connects; process collection queries still -600 |
| [docs/SYSTEM_EVENTS_PROCESS_INTERNALS_20261223.md](docs/SYSTEM_EVENTS_PROCESS_INTERNALS_20261223.md) | round-33 System Events process imports and launchd session probe |
| [docs/KEYCHAIN_WRITE_HANG_20261223.md](docs/KEYCHAIN_WRITE_HANG_20261223.md) | Keychain write hang, orphan cleanup and securityd SIGABRT crashes |
| [docs/CMAKE_3_31_INSTALL_20261225.md](docs/CMAKE_3_31_INSTALL_20261225.md) | DSH stellaros CMake 3.31.6 + cc/c++/ar/ranlib repair and real builds |
| [docs/MLX_LOAD_CPU_ONLY_20261225.md](docs/MLX_LOAD_CPU_ONLY_20261225.md) | DSH llm MLX trustcache fix + CMake CPU-only 0.29.3 running compute |
| [docs/SECURITYD_CSPARSER_TRUSTCACHE_20261225.md](docs/SECURITYD_CSPARSER_TRUSTCACHE_20261225.md) | securityd SIGABRT root cause (csparser -50→0); Keychain write now rc152 auth layer |
| [docs/KEYCHAIN_AUTHORIZATION_SESSION_20261225.md](docs/KEYCHAIN_AUTHORIZATION_SESSION_20261225.md) | exact Keychain error -60008 errAuthorizationInternal; Aqua-session injection probes failed |
| [docs/SYSTEM_PROFILER_TRUSTCACHE_FIX_20261225.md](docs/SYSTEM_PROFILER_TRUSTCACHE_FIX_20261225.md) | system_profiler fixed: 112 reporter CDHashes in trustcache → all 52 datatypes + real data |
| [docs/OPENDIRECTORYD_MODULE_TRUST_SIGSYS_20261225.md](docs/OPENDIRECTORYD_MODULE_TRUST_SIGSYS_20261225.md) | OpenDirectory modules trustcache → new SIGSYS at SystemCache kauth/__identitysvc; dscl remains rc70 |
| [docs/OPENDIRECTORYD_SHIM_FIX_20261225.md](docs/OPENDIRECTORYD_SHIM_FIX_20261225.md) | dscl/dscacheutil fixed via arm64e identitysvc interpose shim + launchd wrapper (PID 13943) |
| [docs/SPOTLIGHT_MDS_CRASH_RELOAD_20261225.md](docs/SPOTLIGHT_MDS_CRASH_RELOAD_20261225.md) | round-57 mds reload: SIGTRAP in MDSObject startupOnMain; jobs unloaded back to disabled |
| [docs/DISKUTIL_HDIUTIL_KEYCHAIN_RECHECK_20261225.md](docs/DISKUTIL_HDIUTIL_KEYCHAIN_RECHECK_20261225.md) | round-58 recheck: Keychain rc152, hdiutil rc1; diskutil list rc1 again, wrappers reloaded then reverted |
| [docs/SAY_TTS_PLUGIN_ARCH_20261225.md](docs/SAY_TTS_PLUGIN_ARCH_20261225.md) | round-59 say: TTS plugins fail compatible-arch check; No speech service/AudioComponentRegistrar missing |
| [docs/SAY_ARCH_AND_AUDIO_REGISTRAR_20261225.md](docs/SAY_ARCH_AND_AUDIO_REGISTRAR_20261225.md) | round-60 say: confirmed arm64e, legacy voices still TTSAQ -50 (0 audio); AudioComponentRegistrar wrapper tried, removed |
| [docs/KEYCHAIN_CREATE_AND_SEARCHLIST_20261225.md](docs/KEYCHAIN_CREATE_AND_SEARCHLIST_20261225.md) | round-61 Keychain: new keychain/search-list/-A all fail; no headless workaround |
| [docs/SAY_AUDIO_REGISTRAR_AGENT_ATTEMPT_20261225.md](docs/SAY_AUDIO_REGISTRAR_AGENT_ATTEMPT_20261225.md) | round-62 say: AudioComponentRegistrar agent mode/original label still not visible; removed |
| [docs/SPOTLIGHT_DISKARB_MDS_RESTORED_20261225.md](docs/SPOTLIGHT_DISKARB_MDS_RESTORED_20261225.md) | round-63 Spotlight: mds trap = missing DiskArb; diskarb+mds+mds_stores running, mdutil still -400 |
| [docs/DISKUTIL_DISKMANAGEMENT_SESSION_20261225.md](docs/DISKUTIL_DISKMANAGEMENT_SESSION_20261225.md) | round-64 diskutil: diskmanagementd running+endpoint but client gets Server not available; unloaded |
| [docs/DISKMANAGEMENTD_BOOTSTRAP_CHECKIN_20261225.md](docs/DISKMANAGEMENTD_BOOTSTRAP_CHECKIN_20261225.md) | round-65 diskmanagementd: bootstrap_check_in strings; debug no failure message; still Server not available |
| [docs/DISKMANAGEMENT_FRAMEWORK_CACHE_AND_DOMAIN_20261225.md](docs/DISKMANAGEMENT_FRAMEWORK_CACHE_AND_DOMAIN_20261225.md) | round-66 diskutil: domain warning shared by working opendirectoryd; framework binary cache-backed/unreadable |
| [docs/ROUND67_CUSTOM_DAEMONS_DISAPPEARED_RESTORED_20261225.md](docs/ROUND67_CUSTOM_DAEMONS_DISAPPEARED_RESTORED_20261225.md) | round-67: custom daemon jobs disappeared without reboot; reloaded and verified; bootstrap_look_up compile failed |
| [docs/DISKMANAGEMENT_BOOTSTRAP_LOOKUP_SUCCESS_20261225.md](docs/DISKMANAGEMENT_BOOTSTRAP_LOOKUP_SUCCESS_20261225.md) | round-68 diskutil: ctypes bootstrap_look_up succeeds for diskmanagementd; Server not available is post-lookup |
| [docs/HDIUTIL_DISKIMAGESIOD_RETRY_20261225.md](docs/HDIUTIL_DISKIMAGESIOD_RETRY_20261225.md) | round-69 hdiutil: diskimagesiod wrapper still -9 even with diskarb stable; create still Device not configured |
| [docs/SPOTLIGHT_MDUTIL_MANUAL_STORE_DIR_20261225.md](docs/SPOTLIGHT_MDUTIL_MANUAL_STORE_DIR_20261225.md) | round-70 Spotlight: creating empty /.Spotlight-V100 does not fix mdutil unknown/-400; removed again |
| [docs/REMAINING_GAPS_ROUND53_20261225.md](docs/REMAINING_GAPS_ROUND53_20261225.md) | round-53 consolidated summary of all unresolved blockers and evidence |
| [docs/FINAL_SMOKE_ROUND71_20261225.md](docs/FINAL_SMOKE_ROUND71_20261225.md) | round-71 regression smoke: fixed core items work; mdutil/diskutil still fail; transient JIT abort |
| [docs/SYSTEM_EVENTS_RETRY_AFTER_DS_FIX_20261225.md](docs/SYSTEM_EVENTS_RETRY_AFTER_DS_FIX_20261225.md) | round-72 System Events: name/version ok, process queries still -600 after dscl/DiskArb/mds fixes |
| [docs/FINAL_ACCEPTANCE_CHECKLIST_ROUND56.md](docs/FINAL_ACCEPTANCE_CHECKLIST_ROUND56.md) | round-56 per-objective checklist: fixed/partial/unresolved with evidence |
| [docs/DISKUTIL_FIXED_ORIGINAL_LABEL_20261225.md](docs/DISKUTIL_FIXED_ORIGINAL_LABEL_20261225.md) | round-74 diskutil FIXED with original label diskmanagementd; hdiutil still fails |
| [docs/SAY_ORIGINAL_LABEL_DAEMON_RETRY_20261225.md](docs/SAY_ORIGINAL_LABEL_DAEMON_RETRY_20261225.md) | round-78 say: original label + -daemon AudioComponentRegistrar retry fails; macosbooter instance observed |
| [docs/FINAL_STATUS_ROUND63_20261225.md](docs/FINAL_STATUS_ROUND63_20261225.md) | round-63 final status: diskutil fixed; remaining blockers and exact current snapshot |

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
