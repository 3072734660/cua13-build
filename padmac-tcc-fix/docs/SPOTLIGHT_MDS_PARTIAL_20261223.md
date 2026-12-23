# Spotlight / mds 部分恢复：服务已运行，但 indexing state 仍未知（2026-12-23，round 18）

## 基线

2026-12-23 23:10 (+0800) 左右：

- `mdutil -s /` → `Spotlight server is disabled.`；`mdutil -i on /` 同样被 disabled 拒绝。
- 没有 macOS 的 mds / mds_stores / mdsync 进程，也没有
  `/.Spotlight-V100`、`/System/Volumes/Data/.Spotlight-V100`、`/private/var/db/Spotlight-V100`。
- macOS 的 `com.apple.metadata.mds.plist`、`...mds.index.plist` 都在 rootfs 的
  `/System/Library/LaunchDaemons`，但宿主 launchctl 未加载它们。

## 新文件与加载（无旧文件，可回滚）

新增两个 `launchdchrootexec` wrapper：

1. `com.macwsguide.macos-mds`
   - Program：`/System/Library/Frameworks/CoreServices.framework/Frameworks/Metadata.framework/Support/mds`
   - MachServices：`com.apple.metadata.mds`、`.legacy`、`.xpcs`、`.cachedelete`
   - SHA-256：`50f16ba23c9d66526d61d83340111ba9d9fbb7ae1a42f57dabd48b6fca8cfda0`
2. `com.macwsguide.macos-mds-index`
   - Program：`.../Metadata.framework/Versions/A/Support/mds_stores`
   - MachServices：`com.apple.metadata.mds.index`、`.index.xpc`
   - SHA-256：`567925b136f30dd42e4e4c256e3d49831692fd2f55dd24ef46b41aa2754cfc9`

设备路径都是 `/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds*.plist`，
由 `sudo -n launchctl load ...` 加载；`launchctl list` 中分别为 `34055 0` 和 `34268 0`。
再次确认 mds 与 mds_stores 在约 1 分钟后仍运行，CPU 0.0%，日志只有重复的 ObjC
class 警告（MDSObjectToken 等），没有崩溃。

## 当前结果：仅部分

- `mdutil -s /` 和 `mdutil -s /private/var` 不再说 “Spotlight server is disabled”，
  改为：

  ```
  /:
      Error: unknown indexing state.
  ```
- `mdutil -i on /` → `Error: unable to perform operation. (-400)` + unknown state，rc 1；
  `mdutil -i on /private/var` → `Error: invalid operation.` + unknown state，rc 1。
- 仍没有生成任何 `.Spotlight-V100` 索引目录。
- 挂载观测：`mount` 显示 `/` 是只读 `disk1s1`，`/private/var` 是 `disk1s2`；
  `/System/Volumes/Data` 是 `../..` 的 symlink。这与标准 macOS
  “Data volume mounted at /System/Volumes/Data” 的布局不同，**THEORY**：mdutil 的
  unknown state 可能和这非标准卷布局有关；尚未证实。
- 所以 mds 服务已从“完全没有”推进到“服务可见、mdutil 会应答”，但 Spotlight
  索引功能没有关闭，不能算修好。

## system_profiler 复核（未修）

用宿主 `timeout` 重测（避免 chroot 内没有 timeout 的假 rc127）：

- `system_profiler -listDataTypes` → 只输出 `Available Datatypes:` 后为空，rc 0；
- `system_profiler -detailLevel mini SPSoftwareDataType` → 没有数据输出，rc 0。
- 数据来源并非完全缺失：`/System/Library/SystemProfiler` 下有 53 个 `.spreporter`，
  `/Library/SystemProfiler` 为空；没有 `/System/Library/PrivateFrameworks/SystemProfiler.framework`。
  机制/根因未再确认。

## 回滚

```
sudo -n launchctl unload /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds.plist
sudo -n launchctl unload /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds-index.plist
sudo -n rm /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds.plist \
             /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-mds-index.plist
```

回滚后 mdutil 应回到 “Spotlight server is disabled.”，两个进程消失。

证据：本目录 `evidence/round32_*`、`scripts/mds/*.plist`。
