# 仍未解决的兼容缺口与根因（round 53 综合，2026-12-25）

> **round88–98 更新：Keychain 已修好。** 解锁既有本地 login keychain（本机测试密码）后
> add/find/delete 均 rc0；设置为 `no-timeout` 并加常驻自动解锁 job，安全锁定与 macOS
> securityd SIGKILL 后均自动恢复。以下第 1 节是 round53 的“疑似无 Aqua session”历史记录，
> 不是当前根因；详见
> [KEYCHAIN_FIXED_UNLOCK_AUTOUNLOCK_20261225.md](KEYCHAIN_FIXED_UNLOCK_AUTOUNLOCK_20261225.md)。

> **round74 更新：diskutil 已修好**（原 label `com.apple.diskmanagementd` 的 diskmanagementd
> wrapper，`diskutil list` rc0 19 行、`diskutil info disk0` rc0；详见
> `DISKUTIL_FIXED_ORIGINAL_LABEL_20261225.md`）。**hdiutil create 仍未修好**。以下第 3 节
> 的 diskutil 记录是 round53 时的历史状态。

目标仍为 **active**；以下项目尚未关闭。已修复项/证据见 README 和 docs/ 各文档。本文件在
round 53 时汇总余下根因，后续若有变化以最新 round 文档为准。

## 1. Keychain 写入/创建：无 Aqua/GUI security session

- 现象：`security add-generic-password` 仍 rc152 / `Unable to obtain authorization for this
  operation`（-60008 errAuthorizationInternal）；find 无条目 rc44；默认 login keychain
  文件存在（`/Users/root/Library/Keychains/login.keychain-db`, 20,460 B）。
- 已排除：securityd abort（csparser bundle trustcache 修复）、目录服务查找（dscl 已修好）、
  默认 keychain 路径、新建专用 keychain、search list 设置、`-A`/显式路径。
- 根因：`SecKeychainCreate`/`SecKeychainCopySearchList`/`SecKeychainSetDefault` invalid，
  SecItem 授权在 root chroot 无 GUI security session 时失败；需要 Aqua session 注入
  （asuser/bsexec 均已失败），尚未找到。
- 证据：docs/KEYCHAIN_AUTHORIZATION_SESSION_20261225.md、
  docs/KEYCHAIN_CREATE_AND_SEARCHLIST_20261225.md、
  docs/DISKUTIL_HDIUTIL_KEYCHAIN_RECHECK_20261225.md；evidence round53/58/61。

## 2. Spotlight 索引：mds 已恢复运行，但 volume state unknown / -400

- round63：mds SIGTRAP 根因是 DiskArbitration 未初始化（debug assert
  `MDSVolumeManager.m:1459 Expected to be able to init DiskArb`）。加载
  `com.macwsguide.macos-diskarbitrationd` 后 mds 与 mds_stores 稳定运行。
- 现状：`mdutil -s /` → `Error: unknown indexing state.`；`mdutil -i on /` → -400 +
  unknown。`/.Spotlight-V100` 已不存在；手动创建空目录也不改变（round70，已删除）。
- 根因：chroot 卷布局（`/System/Volumes/Data` 是一个指回 `/` 的 symlink，非真正可写 Data
  卷挂载；round28/42）导致 mds 不把 `/` 识别为可索引卷。trustcache、mds 服务、store
  目录均已被排除。
- 证据：docs/SPOTLIGHT_DISKARB_MDS_RESTORED_20261225.md、
  docs/SPOTLIGHT_MDUTIL_MANUAL_STORE_DIR_20261225.md、evidence round63/70。
- 下一步：在不破坏现有 rootfs/越狱下让 mds 看到真实 Data 卷或相应 volume record；高风险未试。

## 3. diskutil / hdiutil：DiskManagement client ‘Server not available’ 在 lookup 之后

- round63：DiskArbitration 已可用（mds 依赖它）。
- diskutil：`diskutil list` rc1 `Could not start up a DiskManagement session`；OS_ACTIVITY
  client log 仅 `[framework] Server not available`。
- 已加载 diskmanagementd wrapper（PID running，launchctl endpoint port 0xa9d77）仍失败。
- round68：ctypes `bootstrap_look_up`（bp2055）**成功**拿到
  `com.apple.diskmanagementd` port5635（opendirectoryd libinfo 同样成功，AudioComponentRegistrar
  （未加载）1102）。因此 **不是服务未注册/Mach 名字不存在**；失败发生在 lookup 之后的
  XPC 握手/另一个 server/entitlement。diskmanagementd debug stderr 没有错误（round65）。
- 其 framework 二进制在磁盘上 symlink open 失败（疑在 dyld shared cache），未能提取 client
  服务名字符串（round66）。
- hdiutil create：仍 rc1 `Device not configured`；round69 在 diskarb 稳定后重试旧
  diskimagesiod wrapper 仍 load 后立即 **-9 重启循环**，随后已回滚（plist 删除、binary
  hash 未改）。diskimagesiod -9 的 launchd termination reason 未查明。
- diskutil/hdiutil 仍未修好。证据：docs/DISKUTIL_DISKMANAGEMENT_SESSION_20261225.md、
  docs/DISKMANAGEMENTD_BOOTSTRAP_CHECKIN_20261225.md、
  docs/DISKMANAGEMENT_FRAMEWORK_CACHE_AND_DOMAIN_20261225.md、
  docs/DISKMANAGEMENT_BOOTSTRAP_LOOKUP_SUCCESS_20261225.md、
  docs/HDIUTIL_DISKIMAGESIOD_RETRY_20261225.md；evidence round58/64-69。

## 4. say / 音频：macOS TTSPlugins 不被接受 + TTSAQ -50/语音服务缺失（未修）

- default Samantha 等：8s timeout，只写 4096B header-only AIFF
  （`audio bytes: 0`）；stderr 有 `missing compatible architecture (have 'x86_64,arm64e', need '')`
  对 Maui/Siri TTS bundles、AXSpeechImplementation；MacinTalk 从未加载；之后
  `No speech service`、`AudioComponentRegistrar ... No such process`。
- round60：C helper 读 Mach header 确认 run_bash 下 arm64e（subtype 0x80000002）；venv
  Python 本身是 arm64。`arch -arm64e` 并未改变结果。
- legacy Fred/Albert：rc0 ~0.6s 但 `afinfo` 仍 0.000 sec/audio bytes 0；stderr
  `TTSAQ: failed to start with err -50` ×3、`Provider nil`。这不是超时而是快速失败。
- 尝试加载 macOS AudioComponentRegistrar：自定义 label + daemon、原 label + agent、
  MachServices main+Prefs、OS_ACTIVITY debug → 进程 running 但客户端仍
  `No such process`（round60-62）；wrapper 已回滚。缺服务/连接失败仍未解。
- trustcache 未给 TTS plugins 加（错误是架构不匹配，不是 code-signature）。证据：
  docs/SAY_TTS_PLUGIN_ARCH_20261225.md、docs/SAY_ARCH_AND_AUDIO_REGISTRAR_20261225.md、
  docs/SAY_AUDIO_REGISTRAR_AGENT_ATTEMPT_20261225.md；evidence round59-62。

## 5. System Events process 查询 -600（未再尝试，未修）

- AppleScript 能 `get name/version`，但访问 process/application process 集合返回 -600
  procNotFound；round33 结论可能和 Aqua/session/PID 集合获取有关。`osascript` 本身可用；
  System Events.app 直接启动手动 PID 仍只能 name/version。后续未再动。
- 证据：docs/SYSTEM_EVENTS_PROCESS_QUERIES_20261223.md、
  docs/SYSTEM_EVENTS_PROCESS_INTERNALS_20261223.md、SYSTEM_EVENTS_DIRECT_LAUNCH_20261223.md。

## 6. 其它已知边界

- networksetup core/list/getinfo 已工作，但 `-detectnewhardware` 仍很慢/超时（round39 文档）。
- trustcache 条目重启丢失；自定义 daemon 装载态曾无重启消失（round67，可能是 watchdog），
  已写恢复脚本。当前靠手动 load 既有 plist。
- `say` 的 TTS插件/arch 问题和 AudioComponentRegistrar 是多个 blocker 叠加；未声称有
  任何可用音频输出。

## 7. 当前运行状态（round53 时）

- uptime 15 天，SpringBoard PID 84802，securityd PID 6640 未变；无重启/respring。
- 自定义 loaded：opendirectoryd 23418、diskarbitrationd 23655、mds 23723、
  mds_stores 23743（round67 后恢复版本）。diskmanagementd 未 loaded。
- dscl . -list /Users rc0/117 行；dscacheutil 已修好。mdutil unknown/-400。
- system_profiler、MLX CPU、CMake、Dock/HUD/中文/MPS/Finder/Maps 等此前项的持久文件未动。
