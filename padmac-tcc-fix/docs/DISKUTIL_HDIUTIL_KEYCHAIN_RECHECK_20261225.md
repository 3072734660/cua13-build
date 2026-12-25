# round 58 复测：dscl 修好并未带起 Keychain/hdiutil；diskutil list 当前也回退到 rc1（2026-12-25）

**结论：本轮没有新修好项，但发现一个重要现状回退。** 第 56 轮 dscl/dscacheutil 修好后，
交叉复测 Keychain 与 hdiutil 均无效；同时发现此前（round25/39）验证 rc0 的 `diskutil list`
现在 `rc1`。原因不是我们改了 diskutil/libmachook，而是相关 **wrapper job 当时并未加载**。
本轮尝试加载就绪后仍无法恢复，已把本轮加载的 job 全部 unload 回原状态。

## 1. Keychain 重测（dscl 修好后）

运行 `round52_keychain_write_test.sh` → `round58_keychain_retry_after_dscl.txt`：

- `security add-generic-password ...` 仍 **rc152**，stderr
  `SecKeychainItemCreateFromContent (<default>): Unable to obtain authorization for this operation.`
- `security find-generic-password` 仍 rc44（未找到，未产生条目）；delete rc44。
- securityd PID 6640 未变，最新 securityd `.ips` 仍是 2026-12-24 00:24（无新崩溃）。
- 说明：`errAuthorizationInternal -60008` 不是 Directory Services lookup 造成的；dscl 修好
  不改变需要 Aqua/GUI security session 的授权 blocker。

## 2. hdiutil / diskutil 现状

`round58_hdiutil_retry_after_dscl.sh`：

```
hdiutil create -size 1m -fs HFS+ -volname R58Test /private/tmp/r58_test.dmg
create_rc=1  stderr 47 B: hdiutil: create failed - Device not configured
(临时 dmg 未创建，已确认 /private/tmp/r58_test.dmg 不存在并清理)
```

同一轮 `diskutil list` 返回 rc1：

```
Unable to run because unable to use the DiskManagement framework.
Common reasons include, but are not limited to, the DiskArbitration
framework being unavailable due to being booted in single-user mode.
```

这与 round25/39 文档里 “diskutil list/info rc0” 不一致，于是按旧脚本检查。

### 2.1 本轮开始时 job 未加载

`round58_dm_state.txt`：`launchctl list` 当时没有 `diskmanagementd` 与我们的
`com.macwsguide.macos-diskarbitrationd`（只有系统 `com.apple.diskarbitrationd` 状态 `- 0` 未运行）。
但 plist 文件仍在：

- `/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist`
- `/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskarbitrationd.plist`

### 2.2 尝试 reload：能运行但不恢复服务

1. `round31_reload_diskmanagementd.sh` → PID 15379 状态 running；`diskutil list` 仍
   `Unable to run because unable to use the DiskManagement framework.` rc1。
   job 不再像 round31 那样调用后 -5 SIGTRAP；也**没有新的 diskmanagementd 崩溃报告**
   （最新仍是 2026-12-24 00:18）。
2. `round58_load_diskarbitrationd.sh` 加载既有
   `com.macwsguide.macos-diskarbitrationd.plist` → PID 15573（另见子进程 15642）；
   `diskutil list` 错误变为 **`Could not start up a DiskManagement session`** rc1。
3. 在 diskarb 已运行后再次 reload diskmanagementd → 新 PID 15744，仍
   `Could not start up a DiskManagement session`；等待 >60 秒重试仍同。
4. diskarb 日志 `/var/jb/var/mobile/macos-diskarbitrationd.err` 的末尾：
   `udf.util: open /dev/rdisk2 failed, Operation not permitted` 与多条
   `error: container /dev/rdisk1 is mounted with write access; please re-run with -l.`
   这些日志没有解释 `Could not start up a DiskManagement session`，但它是当前 diskarb 的异常表现。
   diskmanagementd stderr 只有 `launchdchrootexec target=... insert=libmachook` 与
   `launchd service = ...`，没有更多诊断（未开 OS_ACTIVITY debug）。

### 2.3 回滚到本轮前状态

`round58_unload_disk_wrappers.sh` unload 了：

- `/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist`
- `/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskarbitrationd.plist`

之后 launchctl 只剩系统 `- 0 com.apple.diskarbitrationd` 和我们的 opendirectoryd 13943；
`ps` 无 diskmanagementd/diskarbitrationd；`diskutil list` 回到开头同样的 framework unavailable rc1。
没有修改 `libmachook`、mds/diskutil 二进制或 (内容) wrapper plist；只在尝试中 load 过既有
wrapper（旧 reload 脚本会把 `/var/mobile/com.macwsguide.diskmanagementd.plist` 复制回安装路径），
现在已恢复 job 加载态。**在进一步查清前，不应把当前 boot 的 diskutil 写为可用。**

### 2.4 与之前 “rc0” 的关系（未解）

- round31 成功时 `com.macwsguide.macos-diskarbitrationd` 已有一个旧 PID 18546 在跑
  （`round31_try_diskmanagementd.txt`），当时 load diskmanagementd 后立即 diskutil rc0，
  随后 diskmanagementd 才 -5 SIGTRAP。
- 现在按同一 plist 加载，diskarb 的 PID 15573/子进程 15642、diskmanagementd 的 PID
  15379→15744 都能运行，但客户端只得到 “Could not start up a DiskManagement session”，
  且 job 不再出现调用后的 SIGTRAP。可能旧状态依赖当时已有 daemon 的残余上下文/缓存，
  或当前 iOS 上磁盘状态、目录服务、libmachook 版本组合不同；本轮未定位。
- 需要进一步做：对 diskarbitrationd/diskmanagementd 开 `OS_ACTIVITY_DT_MODE=YES` 抓完整
  stderr；查 `diskutil list` 的 client XPC 错误点；检查旧 round25/31 时 diskarb 初始化是否
  走了不同的 Mach service（plist 里名是 `com.apple.macosbooter.DiskArbitration.diskarbitrationd`）；
  重新验证旧 daemon 的 `-5` 是否因我们 CFSTR 后的新 libmachook 而不再发生。

## 3. 当前状态与未受影响项

- dscl/dscacheutil/opendirectoryd 未受影响：`com.macwsguide.macos-opendirectoryd` 仍 PID
  13943；随后可用 dscl 复查。
- mds/mds_stores 保持 round57 的未加载（disabled）状态。
- 未重启/respring；SpringBoard、securityd 未动。
- 本轮没有新增持久文件或配置；只有证据/文档提交。
- 证据：`padmac-tcc-fix/evidence/round58_*`；脚本：`scripts/diskutil/round58_*`（新建）。
