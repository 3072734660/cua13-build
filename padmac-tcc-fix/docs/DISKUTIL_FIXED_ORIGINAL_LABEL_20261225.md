# diskutil 修好：diskmanagementd 必须用原 label `com.apple.diskmanagementd`（round 74，2026-12-25）

## 根因与修复

之前用的 wrapper Label 是自定义 `com.macwsguide.macos-diskmanagementd`（MachServices 仍是
`com.apple.diskmanagementd`）。虽然进程 running、`launchctl print` 有 endpoint，round68
ctypes `bootstrap_look_up` 也成功拿到 `com.apple.diskmanagementd` port5635，但
`diskutil list` 仍 `Could not start up a DiskManagement session` /
`[framework] Server not available`。

**round74 发现关键是 daemon 的 launchd Label 必须是原版 `com.apple.diskmanagementd`**：
把同一 ProgramArguments/MachServices 的 wrapper Label 改成 `com.apple.diskmanagementd` 后，
`diskutil list` 直接 **rc0**，返回真实磁盘列表。

**round75 延迟复核**（`round75_diskutil_state_check.txt`）：约 2 分钟后 diskmanagementd 29165、
系统 diskarb 29031 等均仍 running（CPU0.0），`diskutil list` 仍 rc0 19 行/1066 B，
`diskutil info disk0` rc0，uptime/SpringBoard 未变 → 修复持续。

证据 `round74_dm_applelabel_test.txt`（一次性测试，load → diskutil rc0 → cleanup）：

```
28988 0 com.apple.diskmanagementd
/usr/libexec/diskmanagementd
/dev/disk0 (internal, physical):
...
diskutil_rc=0
```

随后正式安装 KeepAlive=true 的版本（`round74_install_dm_applelabel.sh` /
`round74_install_dm_applelabel.txt`）：

- `/var/jb/usr/macOS/LaunchDaemons/com.apple.diskmanagementd.plist`
  - Label **com.apple.diskmanagementd**（原 Apple label）
  - ProgramArguments: `/var/jb/usr/macOS/bin/launchdchrootexec 0 0 /var/mnt/rootfs /usr/libexec/diskmanagementd`
  - MachServices: `com.apple.diskmanagementd: true`，KeepAlive/RunAtLoad true（保留旧
    EnvironmentVariables/日志路径）。
  - 当前 PID **29165**（running，KeepAlive）。
- **diskutil list**: rc0，stdout **19 行 / 1066 B**，stderr 0；内容 `/dev/disk0 internal physical`,
  `/dev/disk1 synthesized` APFS 卷等。
- **diskutil info disk0**: rc0，读到 `Device Identifier: disk0`、
  `Device / Media Name: APPLE SSD AP1024Q`、容量等真实数据。
- 原 label 生效后，系统 **`com.apple.diskarbitrationd`**（原先是 `- 0` 未运行）也被带起：
  PID29031 运行（user/501 域，program `/usr/libexec/diskarbitrationd`），和之前保留的
  `com.macwsguide.macos-diskarbitrationd` PID23655 并存。两者都没人手动改，是 launchd 原 job
  自然启动。mds 23723 / mds_stores 23743 / opendirectoryd 23418 保持。
- 旧自定义 `com.macwsguide.macos-diskmanagementd` 的 plist 文件仍在
  `/var/jb/usr/macOS/LaunchDaemons/`，但未 loaded；有效的是原 label 的新 loaded plist。
- 结论：**diskutil 现在可用**（list/info）。hdiutil create 仍未解（下一节）。

## hdiutil create 仍失败；diskimagesiod original-label 也不够

- 在 diskutil 修好后 `hdiutil create -size 5m -fs HFS+ -volname R74Test
  /private/tmp/r74_test.dmg` 仍 **rc1 `设备未配置`**，`r74_test.dmg` 未创建。
- 系统原 job `com.apple.diskimagesiod` / `.ram` 在 user/501 loaded 但 state not running，
  path `/System/Library/LaunchDaemons/...`，program `/usr/libexec/diskimagesiod`。
- 尝试把该(未运行)job 替换为 chroot wrapper 并使用原 label `com.apple.diskimagesiod`：
  先 load 报 service already loaded；unload 原 `/System/Library/LaunchDaemons/com.apple.diskimagesiod.plist`
  后 load 我们的原 label wrapper rc0，但立刻 **-9** 重启，hdiutil create 仍设备未配置
  （`round74_diskimages_applelabel_retry.txt`）。
- 已回滚该尝试：unload/删除 `/var/jb/usr/macOS/LaunchDaemons/com.apple.diskimagesiod.plist`，
  重新 load 系统原 job `/System/Library/LaunchDaemons/com.apple.diskimagesiod.plist` rc0，
  状态恢复 `- 0 com.apple.diskimagesiod`/`- 0 ...ram`。diskutil 仍 rc0 确认未受回滚影响。
  **hdiutil 仍未修好，diskimagesiod -9 不是 label 问题。**

## 当前状态

- loaded/running：
  - 原 label `com.apple.diskmanagementd` **29165**（本轮修好 diskutil）
  - 系统 `com.apple.diskarbitrationd` **29031**（原 label 生效后自动出现）
  - 自定义 diskarbitrationd 23655、mds 23723、mds_stores 23743、opendirectoryd 23418
  - 系统 diskimagesiod jobs 为 loaded not running（原始状态）
- 无重启/respring；uptime 15 天。
- 回滚 diskutil：unload/删除
  `/var/jb/usr/macOS/LaunchDaemons/com.apple.diskmanagementd.plist`。注意旧自定义
  `com.macwsguide.macos-diskmanagementd.plist` 文件还在但未 loaded。
- 证据：`padmac-tcc-fix/evidence/round74_*`；plist/scripts 复制在
  `scripts/diskutil/round74_*` (原 label keepalive plist 为
  `round74_dm_applelabel_keepalive.plist`)。
