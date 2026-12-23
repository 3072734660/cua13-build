# networksetup 调查：最小 preferences、configd 失败、libmachook CFEqual PAC trap（2026-12-23，round 22）

**Round 25 update：CFEqual PAC trap 已由 libmachook CFSTR 修复解决；重建后
`-listallhardwareports`、服务列表、`-getinfo "Wi-Fi"` 均 rc0，`detectnewhardware`
虽超过 60s 但最终写出了 Wi-Fi/Ethernet/Thunderbolt 服务配置。见
[LIBCMACHOOK_CFSTR_FIX_20261223.md](LIBCMACHOOK_CFSTR_FIX_20261223.md)。**

## 基线

- `/Library/Preferences/SystemConfiguration/preferences.plist` 原本**不存在**，目录里只有
  `com.apple.Boot.plist`。`networksetup` 的每条命令都先打印
  `cp: /Library/Preferences/SystemConfiguration/preferences.plist: No such file or directory`，
  `-getinfo Wi-Fi` 报 “Wi-Fi is not a recognized network service.”、`** Error: The parameters were not valid.`
- 宿主 `com.apple.configd` PID 22326 是 iPadOS 的 `/usr/libexec/configd`，不是 chroot 的
  macOS configd；rootfs 的 `/usr/libexec/configd` 未运行。

## 本轮所做的改动（仅新建一个最小 preferences 文件）

用 `scutil --prefs` 的 `d.init` / `d.add Version # 1` / `set /` / `commit` 生成了：

`/Library/Preferences/SystemConfiguration/preferences.plist`（root:admin 0644）

```
<?xml version="1.0" encoding="UTF-8"?>
...
<dict>
	<key>Version</key>
	<integer>1</integer>
</dict>
```

此文件此前不存在，无旧文件可备份。改动后：

- `networksetup -getcomputername` → `my-wjh-ipadpro`，rc 0。
- `networksetup -listallnetworkservices` → rc 0，无输出（服务列表为空）。
- `networksetup -detectnewhardware` 打印 `creating network configuration` 后 30s 超时；
  preferences 内容仍是仅 `Version=1`。
- `networksetup -listallhardwareports` 仍 SIGTRAP (rc 133)。
- scutil/networksetup 尝试生成了 `preferences.plist-lock` 与 `preferences.plist.old`（本轮新文件）。

## 尝试并回滚的 macOS configd wrapper

按磁盘管理的同样方法，新增并 load 了 `com.macwsguide.macos-configd`
（`launchdchrootexec … /usr/libexec/configd`，注册原版 10 个 MachServices）。
它被加载到 `user/501` 域，但启动立即崩溃：

- 日志：`*** configd (daemon) failed to start, received signal=11`
- crash：`EXC_BAD_ACCESS`，`KERN_INVALID_ADDRESS at 0x110`；
  栈：`CFMachPortCreate` → `configd +0x2d94`；runs=5，last exit code 70。
- 同时宿主 iPadOS 的 `com.apple.configd` 就在同一个 user/501 domain，已有 10 个 active connections。
  不能安全抢占它。

已执行 `launchctl unload`、删除 `/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-configd.plist`
并确认 launchctl 中不再有该 job。

## listallhardwareports 的崩溃根因线索：与 diskmanagementd 同栈的 PAC trap

`networksetup-2026-12-24-000038.ips`：

- `EXC_BREAKPOINT` / `SIGTRAP`；
  ESR 描述：`(Breakpoint) pointer authentication trap DA`；
  `pc = 0x1855819e0`，`symbolLocation=764` → **CFEqual + 0x2FC**（不是入口；
  round 23 已更正并补充反汇编，见 [CFEQUAL_CRASH_DISASM_20261223.md](CFEQUAL_CRASH_DISASM_20261223.md)）。
- 栈：`CFEqual` ← `libmachook.dylib MacWSIORegistryEntrySearchCFProperty`（两帧）
  ← `SystemConfiguration processNetworkInterface` → `createInterface` → `findMatchingInterfaces`
  → `__SCNetworkInterfaceCopyAll_IONetworkInterface` → `_SCNetworkInterfaceCopyAllWithPreferences`
  → `SCNetworkSetEstablishDefaultConfiguration` → `networksetup`。
- 这与 round 17 `diskmanagementd` 调用返回后的 `CFEqual` PAC trap 完全同栈、同 pc；
  fault-time `x1` 同为 libmachook 中的 CFString 常量（`IOMatchCategory`）。

**结论：networksetup 没有修好。** `listallhardwareports` 甚至在当前最小偏好下仍然 PAC-trap；
该调用点位于 libmachook 的 `MacWSIORegistryEntrySearchCFProperty` hook，但崩溃发生在
CFEqual 内部 +0x2FC，不能直接断言是 hook 的参数或认证调用方式有误。本轮没有改
libmachook；round 23 的后续取证见
[CFEQUAL_CRASH_DISASM_20261223.md](CFEQUAL_CRASH_DISASM_20261223.md)。

## 回滚

```
sudo -n rm /var/mnt/rootfs/Library/Preferences/SystemConfiguration/preferences.plist
sudo -n rm -f /var/mnt/rootfs/Library/Preferences/SystemConfiguration/preferences.plist-lock \
              /var/mnt/rootfs/Library/Preferences/SystemConfiguration/preferences.plist.old
```

删除后 preferences.plist 回到“不存在”的基线；configd wrapper 已在轮中移除。
证据：`evidence/round36_*`；脚本：`scripts/network/round36_*`。
