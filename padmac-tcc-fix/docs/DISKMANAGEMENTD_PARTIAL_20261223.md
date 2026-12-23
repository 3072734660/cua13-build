# macOS diskmanagementd 部分恢复：diskutil list 可返回，但随后 SIGTRAP（2026-12-23，round 17）

**Round 25 update：CFEqual PAC trap 已由 libmachook CFSTR 修复解决；重建后
`diskutil list` / `diskutil info disk0` 正常且无新 crash。`hdiutil create` 仍
`设备未配置`。见 [LIBCMACHOOK_CFSTR_FIX_20261223.md](LIBCMACHOOK_CFSTR_FIX_20261223.md)。**

## 基线

2026-12-23 23:00 (+0800) 左右，宿主 launchctl 中没有 macOS 的
`com.macwsguide.macos-diskmanagementd`，只有已经运行的
`com.macwsguide.macos-diskarbitrationd`。因此 `diskutil` 仍然：

```
diskutil list → Could not start up a DiskManagement session   (rc 1)
```

`hdiutil info` 能打印 framework/driver 版本（rc 0），但 `hdiutil create -size 5m -fs HFS+ ...`
仍失败：`hdiutil: create failed - 设备未配置`（rc 1），没有生成镜像文件。

`/var/mnt/rootfs/System/Library/LaunchDaemons/com.apple.diskmanagementd.plist` 存在，声明的
Mach 服务是 `com.apple.diskmanagementd`，Program 是 `/usr/libexec/diskmanagementd`。
宿主侧的 diskarbitrationd wrapper 已经用 `launchdchrootexec` 运行在私有标签
`com.macwsguide.macos-diskarbitrationd`，但 libmachook 中没有 diskmanagementd 服务名的
改写；这次先尝试把原版 Mach 服务名直接注册给一个 `launchdchrootexec` wrapper。

## 新文件与加载

新增（设备没有旧文件，因此无需覆盖备份）：

`/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskmanagementd.plist`

- `Label` = `com.macwsguide.macos-diskmanagementd`
- `ProgramArguments` = `launchdchrootexec 0 0 /var/mnt/rootfs /usr/libexec/diskmanagementd`
- `MachServices` = `com.apple.diskmanagementd: true`
- 日志：`/var/jb/var/mobile/macos-diskmanagementd.{out,err}`
- `EnvironmentVariables` 和 `POSIXSpawnType`（`Interactive`）按原版 plist 对齐。
- 文件 SHA-256：`5c0df466c0ead3910a1ff59b760a74cb9d293adcdfdf3058399fdd9bee8c653e`

加载命令：`sudo -n launchctl load /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskmanagementd.plist`。
`launchctl print` 显示它在 **user/501** 域里，endpoint
`com.apple.diskmanagementd` 已注册；`ps` 显示 `/usr/libexec/diskmanagementd`。

## 验证结果（部分成功，不可称为修好）

- `diskutil list`：rc 0，返回真实输出（`/dev/disk0` internal physical 1.0 TB、
  `Apple_APFS Container disk1`、System/Data/xART/Hardware/Preboot 卷、disk2 8.4 MB 等）。
- `diskutil list disk0`：rc 0，也能输出。
- **每次调用返回后，`diskmanagementd` 会 SIGTRAP**：
  - `exception`：`EXC_BREAKPOINT`，`termination`：`Trace/BPT trap: 5`；
  - 崩溃栈：`CoreFoundation CFEqual` ← `libmachook.dylib
    MacWSIORegistryEntrySearchCFProperty`（两帧）← `MediaKit MKMediaCreateWithPath`
    ← `diskmanagementd` 的线程栈；
  - 3 份 `.ips`：`diskmanagementd-2026-12-23-225300.ips`（22:52:59）、`225314.ips`
    （22:53:11）、`225340.ips`（22:53:37）；随后 `launchctl print` 显示
    `runs = 4`、`successive crashes = 3`。
  - 加入原版 `POSIXSpawnType=Interactive` 后重载，仍复现同样的 SIGTRAP
    （`runs=1, successive crashes=1`）。KeepAlive 会把它拉起，但这不是稳定修复。
  - `diskutil info disk0` 后续得到 `/bin/bash: ... Trace/BPT trap: 5`（rc 133）。
- `hdiutil create -size 5m -fs HFS+` 仍 rc 1：`设备未配置`，没有生成
  `/private/tmp/cua13_r31_hdiutil_test.dmg`；`hdiutil info` 仍 rc 0。
- `kern.boottime` 未变，未重启、未 respring。

## 结论与后续

这是**未完成的部分修复**：`diskutil list` 的数据可用，但 daemon 每次返回后崩溃，
`hdiutil create` 仍失败，因此 `diskutil/hdiutil` 验收项未关闭。崩溃栈同时把
`libmachook` 的 `MacWSIORegistryEntrySearchCFProperty` hook 列为直接调用帧
（该 hook 只对 `IOMatchCategory == IOAcceleratorES` 做字符串改写）。
不能在没有进一步寄存器/反汇编证据时直接改 hook；下一步需要在
`diskmanagementd` 的崩溃线程上确认 CFEqual 的两个参数、确认 hook 是否把
非预期对象传给了 CFEqual，再做最小化的 A/B。

## 回滚

```
sudo -n launchctl unload /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskmanagementd.plist
sudo -n rm /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskmanagementd.plist
```

这两个动作会恢复“无 diskmanagementd job”的基线；重新测试 `diskutil list` 应回到
`Could not start up a DiskManagement session`。临时 `/var/mobile/com.macwsguide.diskmanagementd.plist`
上传件也可删除。

证据：本仓库 `evidence/round31_*`（包括 3 份崩溃 `.ips`、host launchctl、服务调查、
diskutil/hdiutil 试测、健康检查、重载记录），以及本目录
`scripts/diskmanagementd/com.macwsguide.macos-diskmanagementd.plist`。
