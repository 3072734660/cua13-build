# Objective 逐项验收清单（round 56，2026-12-25）

> **round88–98 更新：Keychain 已修好**（先解锁 locked login keychain， add/find/delete rc0；
> no-timeout + 常驻 30s 自动解锁，securityd SIGKILL 后自动恢复已实测）。下表 Keychain
> “未修”是 round56 时历史状态。

> **round74 更新：diskutil 已修好**（原 label diskmanagementd：`diskutil list` rc0 19 行、
> `diskutil info disk0` rc0；详见 DISKUTIL_FIXED_ORIGINAL_LABEL_20261225.md）；**hdiutil
> 仍失败**。下表“diskutil 当前未修”为 round56 时历史状态，已被 round74 取代。

状态依据 README + 最新 round71 smoke / round72 System Events recheck。**目标尚未全部完成，
仍为 active。** 已修项多数依赖当前 boot trustcache 与已加载 daemon；重启后要重新加 trust/
load（详见各文档）。

| Objective 项 | 状态 | 最新验收 / 证据 |
| --- | --- | --- |
| `open -a Calculator` RBS | 已修（早前验收） | PATH 修复后 `open -a Calculator` rc0、Calculator 出现；docs/RUN_BASH_PATH_FIX_20261223.md、CUA_INPUT_AND_APPLESCRIPT_FIX_20261223.md |
| `osascript` | 已修 | round71 smoke：`osascript -e 'return 1+1'` → 2；AppleScript/Finder scripting 早前通过；docs/CUA_INPUT_AND_APPLESCRIPT_FIX_20261223.md |
| Perl / Ruby | 已修（默认入口） | round71：`perl`→/usr/local/bin/perl（42、JSON::PP ok），`ruby`→/usr/local/bin/ruby（42、StringIO ok）；docs/PERL_MACPORTS_FIX_20261223.md、RUBY_MACPORTS_FIX_20261223.md、RUBY_OPTIONAL_EXTS_FIX_20261223.md |
| chroot sudo | 已修 | PATH 修复后 `sudo -n id -u`→0；docs/RUN_BASH_PATH_FIX_20261223.md |
| Keychain | **已修（legacy 文件型；DP 仍有边界）** | round88–98：GetStatus=0x2 locked → 解锁后 add/find/delete rc0；no-timeout + 常驻 30s 自动解锁，手动锁定和 macOS securityd SIGKILL 后均恢复；docs/KEYCHAIN_FIXED_UNLOCK_AUTOUNLOCK_20261225.md |
| Spotlight | **部分/未完全** | mds 已恢复 running（diskarb 修复），但 `mdutil -s /` unknown，`-i on` -400，无 .Spotlight-V100；docs/SPOTLIGHT_DISKARB_MDS_RESTORED_20261225.md、SPOTLIGHT_MDUTIL_MANUAL_STORE_DIR_20261225.md |
| diskutil | **已修**（round74，原 label diskmanagementd） | `diskutil list` rc0 19 行、`diskutil info disk0` rc0；docs/DISKUTIL_FIXED_ORIGINAL_LABEL_20261225.md |
| hdiutil | **未修** | round69：create rc1 Device not configured；diskimagesiod wrapper -9 已 rollback；docs/HDIUTIL_DISKIMAGESIOD_RETRY_20261225.md |
| networksetup | 核心已修；detect 仍慢 | round71 `-listallhardwareports` 23 行；getinfo/list 早前通过；`-detectnewhardware` 超时；docs/NETWORKSETUP_PARTIAL_20261223.md、LIBCMACHOOK_CFSTR_FIX_20261223.md |
| locale | 已修 | 默认 run_bash `LANG=LC_ALL=en_US.UTF-8`、`locale charmap`→UTF-8；docs/RUN_BASH_PATH_FIX_20261223.md |
| xcrun / git | 已修 | 默认 PATH 修复后 `git 2.39.2`、`xcrun` 可用；docs/RUN_BASH_PATH_FIX_20261223.md |
| 音频 / `say` | **未修** | 默认 voice 超时 / 4096B header-only；TTSPlugins 架构不兼容 + TTSAQ -50；AudioComponentRegistrar wrapper 无改善已回滚；docs/SAY_TTS_PLUGIN_ARCH_20261225.md、SAY_ARCH_AND_AUDIO_REGISTRAR_20261225.md |
| system_profiler | 已修 | round71 `SPHardwareDataType` 417 B；52 datatypes/112 reporters trust；docs/SYSTEM_PROFILER_TRUSTCACHE_FIX_20261225.md |
| dscacheutil | 已修 | round71 `dscacheutil -q user` 936 行；docs/OPENDIRECTORYD_SHIM_FIX_20261225.md |
| dscl | 已修 | round71 rc0 117 行；docs/OPENDIRECTORYD_SHIM_FIX_20261225.md（round55-56） |
| System Events process 查询 | **未修** | round72 重测 name/version rc0，count/exists/get every process 仍 -600；docs/SYSTEM_EVENTS_RETRY_AFTER_DS_FIX_20261225.md |

其它已修补充（不属于 Objective 最低列表）：TCC Accessibility/ScreenRecording、Settings 白屏、
Files mapping、3D 工作区 5 app AMFI、OrcaSlicer wizard、MLX CPU-only 0.29.3、CMake 3.31.6/
静态库、Dock/HUD/中文/MPS/Finder/Maps 等；见 README 的修复记录。

## 当前运行态（round71/72 后）

- uptime 15 天，SpringBoard 84802，securityd 6640；无重启/respring。
- loaded 自定义 daemon：opendirectoryd 23418、diskarbitrationd 23655、mds 23723、
  mds_stores 23743；还有未被我 load 的 `com.macwsguide.macos-locationd` 26001；
  diskmanagementd/diskimagesiod 均未 loaded。
- `/usr/local/bin/perl` `/usr/local/bin/ruby` 是已修默认入口；直接 `/usr/bin/perl` 仍失败
  （旧系统入口，不是回归）。
- Trustcache 及 daemon loaded 状态易失；round67 曾无重启丢失，用
  `scripts/spotlight/round67_restore_daemons_after_unload.sh` 恢复（先提升权限/经 USB）。
- 关键异常：偶发 `MACWS-JIT authorization failed / isJITEnabled assertion`（cc 一次、wc
  一次），重试/home 代码后常恢复；机制未查明，写在高负载/locationd 出现附近。
