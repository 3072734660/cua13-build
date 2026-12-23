# hdiutil create 仍失败：diskimagesiod wrapper 尝试与回滚（2026-12-23，round 29）

`hdiutil info` 正常，但 `hdiutil create -size 5m -fs HFS+` 一直报 `设备未配置`。
本轮尝试补齐 macOS `diskimagesiod` 服务。

## 观察

- host launchctl：`com.apple.diskimagesiod`、`com.apple.diskimagesiod.ram` 的
  loaded 状态是 `- 0`（loaded 未运行，host iPadOS 服务）。
- rootfs 有 `/System/Library/LaunchDaemons/com.apple.diskimagesiod.plist`，
  ProgramArguments 是 `/usr/libexec/diskimagesiod`；MachServices
  `com.apple.diskimagesiod.xpc`、`com.apple.diskimagesiod.cachedelete`。
- 该二进制存在且为 root:wheel 2843856 bytes，sha256
  `63e2539e34008c4d60700ea16123f851db205ecd8e85844982e6689ad9bb7dd3`。

## 尝试（已回滚）

按已工作的 diskarbitrationd wrapper 模板创建了
`com.macwsguide.macos-diskimagesiod`，用 `launchdchrootexec 0 0 /var/mnt/rootfs
/usr/libexec/diskimagesiod`，注册原版两个 MachServices，KeepAlive/RunAtLoad。
load rc=0，但服务立刻 `-9`：

```
launchctl print user/501/com.macwsguide.macos-diskimagesiod
  state = spawn scheduled
  runs = 13
  last exit reason = OS_REASON_EXEC
```

猜测是 trustcache/签名，但 `sign_installed.sh` 的 `sign_tree` 只接受目录（传单个文件只是
`skip (not found)`，文件其实存在）。随后只对临时目录里的副本调用
`sign_installed.sh /var/mnt/rootfs/private/tmp/r43_diskimagesiod_sign`：
`newly-trusted=1`，CDHash `635d79008c103e238df56e482c8c40ef7d267dc6`；但该 CDHash
与原文件完全相同（ldid -S… -M 后 sha256 仍是原值 63e253…），job 重启后依旧 -9。
手动直接运行 `launchdchrootexec 0 0 /var/mnt/rootfs /usr/libexec/diskimagesiod` 返回
rc0 且不留下进程，也没有 stderr；hdiutil create 仍报 `设备未配置`。

因此失败点在 exec / launchd 服务层面（`OS_REASON_EXEC`，launchd print 还有
`needs proxy` 属性），不是 hdiutil 客户端参数。host 的同名服务已 loaded 也可能是冲突来源；
没有继续硬推。

## 回滚

`launchctl unload` 并删除 wrappers plist（`ls` 确认不存在）；launchctl 只剩 host 的两个
Apple 服务。删掉临时签名目录和测试 dmg 路径。diskimagesiod sha256 与备份
`/var/jb/var/mobile/r43_diskimagesiod_pre_sign` 一致（未改变原文件）。hdiutil create
复测仍 rc1 `设备未配置`。

**未修好**。下一步若要继续：从 launchd 的 OS_REASON_EXEC 具体码/日志入手，
或解决 host 同名 MachServices 域冲突；避免仅靠 re-sign 重试。

证据：`evidence/round43_*`；脚本：`scripts/libmachook/round43_*`。
