# diskutil round 64：diskarbitrationd 已稳仍 “Server not available”；diskmanagementd 有 endpoint 但 DiskManagement 客户端连不上（2026-12-25）

**仍未修好 diskutil/hdiutil。** round63 加载 diskarbitrationd 后 mds 已稳定，说明 DiskArbitration
本身现在工作。本轮重新加载已有 diskmanagementd wrapper，确认进程/endpoint 存在，但
`diskutil list` 仍失败：这次错误从 “DiskManagement framework unavailable” 变为
“Could not start up a DiskManagement session”，OS_ACTIVITY debug 深入看到
`[framework] Server not available`。

## 1. 加载状态与结果

当前已有稳定 job（round63 保留，未动）：
- `com.macwsguide.macos-diskarbitrationd` PID20285
- `com.macwsguide.macos-mds` PID20596 / `macos-mds-index` PID20636
- `com.macwsguide.macos-opendirectoryd` PID13943

`round64_load_diskmanagement_retry.sh` load 既有
`/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist`：

```
load_dm_rc=0
21138 0 com.macwsguide.macos-diskmanagementd
ps: 21138 00:02 /usr/libexec/diskmanagementd
diskutil list (5s 内立即):
  Could not start up a DiskManagement session
  diskutil_rc=1
```

之后 PID21138 仍在 running；mds/mds_stores/diskarb 都不受影响。

## 2. launchctl print 与 client 细日志

`round64_dm_print_then_unload.txt`（`launchctl print` 子命令有提示 “Please switch to
user/foreground/com.macwsguide... service identifier”，但仍有下列输出）：

```
state = running
program = /var/jb/usr/macOS/bin/launchdchrootexec
pid = 21138
last exit code = (never exited)
XPC_SERVICE_NAME => com.macwsguide.macos-diskmanagementd
endpoints = { port = 0xa9d77 }
```

说明磁盘服务进程在跑、launchd 里也有 endpoint/port（不是 early crash，也没有新 crash).
diskmanagementd err 仍只是 launchdchrootexec 启动行，没有内部错误。

`round64_diskutil_debug_client.sh` 用 `OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug`
运行 `diskutil list`，stderr 898 B，最关键的客户侧日志：

```
diskutil[...] [framework] Server not available
Could not start up a DiskManagement session
```

（另外只有 User Defaults cfprefsd 警告。）所以现在不是 DiskArb 初始化失败，而是
**DiskManagement framework 找不到可用的 server/连接**；虽然 launchd 对该 job 有 endpoint，
客户端 Lookup/XPC 仍得到 Server not available。

## 3. 清理

随后再次 `launchctl unload` 了 diskmanagementd 并确认它不在 launchctl/ps；**保留**
`diskarbitrationd`、`mds`、`mds_stores`、`opendirectoryd` 四个稳定 job（round63 状态）。
没有修改 diskmanagementd plist/binary；没有新 trustcache；没有重启/respring。
`round63_final_state` 那种状态仍是当前，mds 不因本轮 dm 重载而回归。

## 4. 下一步

1. 检查 `diskmanagementd` 实际调用 `bootstrap_check_in` 的服务名是否与 wrapper MachServices
   的 `com.apple.diskmanagementd` 一致；对二进制 `strings | grep com.apple.` 和
   `launchctl print` endpoint name 核对。
2. 与 round60-62 AudioComponentRegistrar 的 “进程 running但 Mach lookup no such process” 对比：
   都是 mach service 对外不可见；可尝试 provider 端 `lsmp -p <pid>`（若可用）/ `bootstrap_look_up`
   实测。可能要从 `launchd` 加载 domain（`launchctl print` 的 user/foreground 提示）入手。
3. 若要测 `hdiutil create`，仍需先让 `diskmanagementd` 服务可达（hdiutil info 本身 rc0）。

## 5. 证据

`padmac-tcc-fix/evidence/round64_load_diskmanagement_retry.txt`、
`round64_dm_print_then_unload.txt`、`round64_diskutil_debug_client.txt`；脚本在
`scripts/diskutil/round64_*`。
