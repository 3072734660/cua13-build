# dscl / opendirectoryd：wrapper 启动即 abort，nodeconfig 初始化深挖（2026-12-23，round 30）

`dscl . -list /Users` 仍 rc70 `eServerError`；macOS opendirectoryd 没运行。本轮建 wrapper
尝试启动它，得到一致的 SIGABRT，并定位到 `_update_nodeconfig_from_config` 的 fatal 分支。

## wrapper 尝试（已回滚）

- 用 launchdchrootexec 0 0 /var/mnt/rootfs /usr/libexec/opendirectoryd，
  注册原 plist 的 7 个 MachServices（`com.apple.system.opendirectoryd.*`,
  `DirectoryService.*`, `opendirectoryd.osWatchdog`, private rpc）；**故意去掉**
  原始 plist 的 `_PanicOnCrash`（避免加剧）。
- load rc0，但很快 -6 / SIGABRT，KeepAlive 反复重启；`dscl . -list /Users` 挂起，
  2 分钟后手动 kill 了 dscl PID 71335（`timeout 30` 未收掉 chroot 子进程）。
- 卸载并删除 `com.macwsguide.macos-opendirectoryd` wrapper；无残留 dscl，launchctl 无
  opendirectoryd 项。opendirectoryd 文件未改，sha256
  `42f365946f7b5a6fef8294dd1a7b959083312f99e6334c7fbd3cbf041e7e7a61`。

## crash 与反汇编

`opendirectoryd-2026-12-24-003927.ips`（pid 72107，EXC_CRASH/SIGABRT）主线程栈：

```
__pthread_kill → pthread_kill → libsystem_c
_update_nodeconfig_from_config +1892        (imageOffset 0x47404)
___odnodeconfig_load_if_necessary_block_invoke
_dispatch_client_callout → _dispatch_once_callout
_odnodeconfig_load_if_necessary → odpidinfo_copy_node_internal
_try_forever_to_open_node → daemon_startup → main
```

下载 `/usr/libexec/opendirectoryd`（fat，arm64e slice fileoff 0x114000，
__TEXT vmaddr 0x100000000），按 imageOffset 0x47404 反汇编：

- 0x47404 是 `bl 0x68788` 的返回地址；0x68788 是 GOT stub，经 0x100080598 绑定到
  `_abort`（dyld_info -fixups 证实）。
- 前置逻辑：0x473e4 `_os_log_type_enabled(log, 0x10)`（log 在 x20）。
  stub 0x69348 的 GOT 是 0x100080b78，chained fixup 低 16 位 0x016f，对应 import
  `_os_log_type_enabled`。
- 返回 true → 0x473f4..0x473fc 调 `__update_nodeconfig_from_config.cold.1`
  (0x66198，记录日志) → 0x47400 `_abort`；返回 false **也**走到 0x47400 `_abort`。
  所以 `_update_nodeconfig_from_config` 是 fatal 配置校验，日志之后必 abort。

为排除“os_log 在 chroot 不可用导致异常”，编译了 arm64e 小测试（在 chroot 内
clang -isysroot $(xcrun --show-sdk-path)，sign_installed 签入 trustcache）：
`log=0x... error=1 default=1 info=1 debug=0 fault=1`。os_log error 正常，不是返回值问题。

## 配置文件与剩余缺口

- `/var/db/dslocal/nodes/Default` 存在（users/groups/computers/networks/aliases），
  `/System/Library/OpenDirectory/Configurations` 有 Local.plist 等 6 个 plist。
- `/Library/OpenDirectory/Configurations` 不存在；`/Library/Preferences/OpenDirectory/Configurations`
  只有 Contacts.plist、Search.plist。正是哪些 nodeconfig 条件不满足尚未确定；
  `log show` 在 chroot 里无 opendirectoryd 输出（拿不到 cold.1 的日志文本）。

下一步：从 cold.1 的参数/字符串复原 fatal 日志内容，或找到日志落盘方式，确定缺失的
nodeconfig 条目。**dscl 仍解锁失败**。本轮无持久配置改动（wrapper 和测试临时文件均已清理）。

证据：`evidence/round44_*`（crash、disasm、imports、oslog 测试）；脚本
`scripts/libmachook/round44_*`。
