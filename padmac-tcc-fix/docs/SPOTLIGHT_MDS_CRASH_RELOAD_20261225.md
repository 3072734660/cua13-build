# Spotlight 重载试验：mds 启动期 SIGTRAP，未修好，已恢复到 disabled 基线（2026-12-25）

**本轮没有修好 Spotlight。** 在第 56 轮新增的 trustcache/OpenDirectory 之后，本轮快速复测
剩余项：本轮开始时 mds/mds_stores job 并未加载、`mdutil -s /` 为
`Spotlight server is disabled.`；重载旧的 `com.macwsguide.macos-mds(.index)` wrapper 后
`mds_stores` 能运行（PID 14617，约 1 分钟稳定），但 `mds` job 以 **-5/SIGTRAP** 反复崩溃
（21:49–21:50 多份新 `.ips`）。这比之前 round42 的 “两个都 alive → mdutil unknown” 更早失败。
已 unload 两个 mds wrapper 回到 disabled 基线，无残留进程；未改任何文件。

## 1. 复测现状

`round57_remaining_probe.txt`（在 round56 修复后）：

- `hdiutil info` rc0，stdout 55 字节（本轮没测 create）；
- `mdutil -s /` → `Spotlight server is disabled.` rc0；
- `/.Spotlight-V100`、`/System/Volumes/Data/.Spotlight-V100` 均不存在；
- 进程表只有 securityd 6640、opendirectoryd 13943；没有 mds/mds_stores；
- `launchctl list` 只有系统 diskimagesiod jobs（未运行）和我们的 opendirectoryd wrapper；
- `/System/Library/Spotlight` 仍有 18 个 `.mdimporter`，本轮**未动它们的 trustcache**。

## 2. 重载 wrapper 的结果

使用既有 `round42_restart_mds_retry.sh`（它会 unload/load 两份 plist）：

- `unload` 报 `Could not find specified service`（说明当时确实未加载）；
- load 后 mds_stores 进程 14617 出现并稳定；
- 但 launchctl：`14617 0 com.macwsguide.macos-mds-index`；`- -5 com.macwsguide.macos-mds`
  → mds 立刻退出（SIGTRAP/5）；`ps` 只有 mds_stores；
- `mdutil -s /` 仍 `Spotlight server is disabled.`；`mdutil -i on /` 也直接 disabled
  （无旧 round42 的 unknown/-400，因为 mds 根本起不来）；
- 崩溃日志集中在 21:49–21:50：`mds-2026-12-25-*.ips`、`ExcUserFault_mds-*.ips`
  （mds 反复重启，已及时 unload 停止）。

## 3. 最新 mds 崩溃（round57_mds-2026-12-25-215046.ips）

```
exception: EXC_BREAKPOINT, signal SIGTRAP (Trace/BPT trap 5)
frames (faulting thread 0):
  0  mds+0x39dfc
  1  mds+0x39dfc
  2  mds+0x3abec
  3  mds+0x3b1f0
  4  mds_dispatch_nocopy_wrapper +112  SpotlightServerKit
  5  _dispatch_client_callout
  6  _dispatch_sync_invoke_and_complete_recurse
  7  -[MDSObject startupOnMain:group:] +124  SpotlightServerKit
  8  mds+0xd2bc
  9  start
```

- 是 `EXC_BREAKPOINT/SIGTRAP`（不是之前的 nodeconfig abort，也非 dlopen/trustcache 文案），
  调用链在 SpotlightServerKit 的 `-[MDSObject startupOnMain:group:]` → mds 内 dispatch wrapper。
  高度可能是 mds 初始化里的 trap/assert（例如卷/配置条件），**具体断言文案需下载 mds
  二进制按 offsets 反汇编/查字符串，本轮未做**。
- 与本轮其他修复的关系：我们只是执行了旧 wrapper 的 unload/load；没有改 mds 二进制、
  没改 mds plist、没加 importer trustcache。trustcache 新增的是 OpenDirectory modules、
  csparser、system_profiler reporters、mlx shims 等，mds 崩溃发生在系统 SpotlightServerKit
  正常加载之后，不是 dlopen 被 AMFI 拒。
- 本轮未证明这种 SIGTRAP 是 mds 从 round42 之后一直存在，还是之后某个变化引入；
  能确认的是当前 boot 重载即崩，不能宣称 Spotlight 可用。

## 4. 清理/回滚与当前状态

- `round57_stop_mds_loop.sh`：unload `com.macwsguide.macos-mds` 停止崩溃循环（mds_stores
  仍暂留）；`round57_restore_mds.sh`：再 unload `com.macwsguide.macos-mds-index`。
- 当前 launchctl 无任何 mds 项；`ps` 无 mds/mds_stores；`mdutil -s /` →
  `Spotlight server is disabled.`（回到本轮前状态）。
- 无持久文件改动；没有修改 mds wrapper plist（仍在 `/var/jb/usr/macOS/LaunchDaemons/`，下次
  需要复现可再 load，但会崩，别把 KeepAlive 变成循环）。
- 其他已修状态未受影响：opendirectoryd wrapper PID 13943、dscl/dscacheutil 正常（本轮未动）。

## 5. 下一步

1. 下载 `/System/Library/Frameworks/CoreServices.framework/Frameworks/Metadata.framework/
   Versions/A/Support/mds`，按 image offset 0x39dfc 等反汇编 + 查对应字符串，确定
   `MDSObject startupOnMain` 内的 trap 断言；或对 mds 打开启动日志重定向 `OS_ACTIVITY_DT_MODE=YES`
   拿启动前最后一条日志。
2. 若是 volume layout（round28 记录的 `/System/Volumes/Data -> ../..` 只读 root），考虑
   mds 需要的卷枚举/索引位置；不要通过直接修改只读 root 的挂载危及 jailbreak。
3. 在 mds 能持续运行前，不需要先做 18 个 `.mdimporter` 的 trustcache；
   importer trust 只能解决 dlopen 失败，不能解决当前 `MDSObject startupOnMain` 启动 trap。

## 6. 证据

`padmac-tcc-fix/evidence/round57_*`：`remaining_probe.txt`、`mds_files.txt`、
`restart_mds_retry.txt`、`mds_state.txt`、`mds-2026-12-25-215046.ips`、`stop_mds_loop.txt`、
`restore_mds.txt`。脚本在 `scripts/spotlight/`（本轮新建，从 workdir 复制 round57）。
