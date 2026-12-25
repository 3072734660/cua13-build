# 最终状态（round 63，2026-12-25）

> **round88–98 更新：Keychain 已修好。** 根因修正为 login keychain 处于 locked/read-only
> （`SecKeychainGetStatus`=0/状态0x2）；用已知本机测试密码解锁后 add/find/delete 均 rc0，
> 并加 no-timeout 与常驻 30s 自动解锁 job；SIGKILL macOS securityd 后自动恢复已实测。
> 以下“仍未解 1. Keychain”是 round63 时历史状态；详见
> [KEYCHAIN_FIXED_UNLOCK_AUTOUNLOCK_20261225.md](KEYCHAIN_FIXED_UNLOCK_AUTOUNLOCK_20261225.md)。

目标仍未全部完成（active）。本文件为最终验收摘要，详细修复/证据见 README 与各 docs；
round53 的 REMAINING_GAPS 与 round56 checklist 中 diskutil 的记录已被 round74 修复取代。

## 本轮最终设备快照（round79_final_snapshot / round77 脚本）

- uptime 15 天 2:56；SpringBoard PID **84802**；securityd 6640；无重启/respring。
- 运行 daemon（均 0.0% CPU）：opendirectoryd **23418**、自定义 diskarbitrationd **23655**、
  mds **23723**、mds_stores **23743**、系统 `com.apple.diskarbitrationd` **29031**、
  原 label `com.apple.diskmanagementd` **29165**。
  另有系统自动出现的 `com.macwsguide.macos-locationd` 26001（非我加载）。
- `dscl . -list /Users` → **rc0，117 行**。
- **`diskutil list` → rc0，19 行/1066 B，stderr0**；**`diskutil info disk0` → rc0**。
- `mdutil -s /` → 仍 `Error: unknown indexing state.`（无索引）。

## 已修并已验证（Objective 项）

- `open -a Calculator` RBS、osascript（1+1=2；Finder scripting 早前通过）
- Perl/Ruby（默认 PATH：`/usr/local/bin/perl` 5.34、`/usr/local/bin/ruby` 3.3；42 / JSON::PP /
  StringIO ok；系统旧 `/usr/bin` 入口仍失败但不属回归）
- chroot sudo、locale、xcrun/git（PATH 修复）
- networksetup 核心 list/getinfo（`-detectnewhardware` 仍慢/超时，部分）
- system_profiler（SPHardwareDataType 417 B）
- dscacheutil（936 行）；dscl（117 行）
- **diskutil**（round74：原 label diskmanagementd，有 KeepAlive 持久文件并持续有效）
- 附加：TCC/辅助功能、Settings 白屏、Files mapping、3D apps AMFI、OrcaSlicer、MLX CPU-only、
  CMake、Dock/HUD/中文/MPS/Finder/Maps 等（README 有记录）

## 仍未解（根因）

1. **Keychain** — 无 Aqua/GUI security session；add rc152/-60008；新建 keychain/search list/-A
   全失败。见 KEYCHAIN_CREATE_AND_SEARCHLIST_20261225.md、REMAINING_GAPS_ROUND53。
2. **Spotlight 索引** — mds 已恢复（diskarb 修复），但 mds 不认卷：mdutil unknown/-400，
   空 .Spotlight-V100 也无效（已删）。见 SPOTLIGHT_DISKARB_MDS_RESTORED / 
   SPOTLIGHT_MDUTIL_MANUAL_STORE_DIR。
3. **hdiutil create** — 仍 rc1 Device not configured；diskimagesiod wrapper（自定义 label、
   原 label、diskarb 稳定时）均 -9，已 rollback 恢复 system job；trustcache CDHash
   635d7900… 仍在、非 trust 问题。见 HDIUTIL_DISKIMAGESIOD_RETRY / DISKUTIL_FIXED_ORIGINAL_LABEL。
4. **音频/say** — macOS TTSPlugins（Maui/Siri/AXSpeechImplementation）arm64e 被 dyld 判
   missing compatible architecture；MacinTalk 未加载；legacy Fred/Albert 也 TTSAQ err -50，
   4096B header-only、audio bytes 0。AudioComponentRegistrar wrapper（自定义原label、
   daemon/agent 各组合）无改善并回滚，但后来系统自动出现
   `com.apple.macosbooter.audio.AudioComponentRegistrar` 25472（未查根因）。见 SAY 系列文档。
5. **System Events process 查询** — name/version rc0；process/count/exists 仍 -600。
6. networksetup `-detectnewhardware` 仍慢/超时（部分）。

## 运行/持久性注意

- trustcache 重启后丢失（OpenDirectory modules、shim、csparser、reporters 等）。
- 自定义 daemon 装载态曾在无重启时全部消失（round67），已用
  scripts/spotlight/round67_restore_daemons_after_unload.sh 恢复；
  round74 diskutil 依赖原 label plist `/var/jb/usr/macOS/LaunchDaemons/com.apple.diskmanagementd.plist`
  与系统 diskarbitrationd 29031。重启后需重新加 trust 并 load。
- 偶发 MACWS-JIT auth abort（cc/wc 各一次，重试通常正常）；watchdog/locationd 出现在
  高负载期，原因未查。不要将这些易失状态说成永久。
- 无重启/respring；未动 SpringBoard/RunningBoard；此前 Dock/HUD/中文/MPS/Finder/Maps 修复文件未回滚。

## 关键提交（最近）

- 816122a5 / d5cba594 / df31002b diskutil 修复 + 持久验证 + 最终快照
- 53ad128e diskimages trust 排查；1005f68a say AudioComponentRegistrar 原 label retry
- README 与 docs/evidence/round* 为详细验收材料。
