# Spotlight 在 CFSTR 修复后的重试与卷布局检查（2026-12-23，round 28）

libmachook 修复后，`mdutil -s /` 仍 `Error: unknown indexing state.`，
`mdutil -i on /` 仍 `-400`。本轮排除了“旧 libmachook 的 MDS 进程”这一变量：

- `launchctl unload/load` 了 `com.macwsguide.macos-mds` 与 `...-mds-index`，新 PID
  69488 (mds) / 69491 (mds_stores)，均重新加载当前 libmachook。
- 结果不变：`mdutil -s /` unknown；`mdutil -i on /` -400；仍没有
  `/.Spotlight-V100`、`/System/Volumes/Data/.Spotlight-V100` 或
  `/private/var/db/Spotlight-V100`。

## 卷布局是当前最可疑根因

chroot 的 `mount`（节选）：

```
com.apple.os.update-…@/dev/disk1s1 on / (apfs, read-only, ...)
/dev/disk1s2 on /private/var (apfs, ...)
```

`df / /System/Volumes/Data /private/var` 三行都报 `/dev/disk1s2 … /`。
`/System/Volumes/Data` 是符号链接 `../..`，解析回只读 `/`，并不是真正的 Data 卷挂载。
`mdutil -s -a` 不打印任何卷；`mdutil -s /System/Volumes/Data` 与显式 `-i on` 同样
unknown / -400；`mdutil -E /` 也 unknown。

这与正常 macOS 的 `/System/Volumes/Data` 真实挂载 + firmlink 不同。因此 mds 即使两个进程
都活着，mdutil 也无法把 root 识别成一个可索引卷。下一步需要**在不破坏现有 rootfs 布局的
前提下**让 mdutil / MDS 看到 Data 卷（或查明其卷识别接口需要的挂载条件），再试启用。

本轮无新的持久配置改动（仅重载了之前建立的 mds 两个 LaunchAgent 作业）；
boottime 未变。证据：`evidence/round42_*`；脚本 `scripts/libmachook/round42_*`。
