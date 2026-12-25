# dscl / opendirectoryd 第二轮：模块 trustcache 修复了 fatal config abort，下一层是 SystemCache kauth SIGSYS（2026-12-25）

**本轮进展：dscl 仍未修好（仍 rc70 eServerError，opendirectoryd 无法保持运行）。**
**后续 round 56 已修好：见 [OPENDIRECTORYD_SHIM_FIX_20261225.md](OPENDIRECTORYD_SHIM_FIX_20261225.md)。**
但把上一轮“nodeconfig 校验 fatal”推进到了下一层，找到并修复了真正的第一步根因：

1. `OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug /usr/libexec/opendirectoryd`
   的 470 行 stderr 日志显示，之前 abort 的真实原因是 OpenDirectory 的模块 bundle
   **dlopen 失败**（`SystemCache.bundle`、`PlistFile.bundle`），于是 Local node 找不到
   session module，最后 `No modules for .../Local.plist - aborting`。
2. 给 `/System/Library/OpenDirectory/Modules` 下 15 个 bundle 的 30 个 slice CDHash 加
   trustcache 后，opendirectoryd 能加载全部模块、注册大量 RPC、越过旧 `_update_nodeconfig_from_config`
   abort，**但随后在 `SystemCache` 的 kernel kauth listener 调 `__identitysvc` 时
   SIGSYS (Bad system call, rc140)**。
3. `OD_DEBUG_MODE=1` 未启用 debug 模式（日志里没有 debug banner，也没有 `_debug` Mach
   服务名），不能绕过；`__identitysvc` 是 iPadOS 内核不支持的 macOS kauth 私有 syscall，
   要继续需要二进制级绕过（例如禁用 SystemCache kauth listener / interpose），本轮未做。

## 1. 复测与完整日志（修复前）

- `dscl . -list /Users`（宿主 timeout 包住 run_bash）→ `Operation failed with error:
  eServerError`，**rc70**。没有 opendirectoryd 在运行，也没有残留 dscl。
- 直接启动 `OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug /usr/libexec/opendirectoryd`
  （`round55_od_full_log.sh`）得到 rc134、470 行 / 70,277 字节 stderr。关键行：
  - `Unable to load bundle /System/Library/OpenDirectory/Modules/SystemCache.bundle:
    The bundle "SystemCache" couldn't be loaded because it is damaged or missing necessary
    resources.`，下一行 dlopen 错误是 `fat file, but missing compatible architecture
    (have 'x86_64,arm64e', need '')`；
  - 同型 `Unable to load bundle .../Modules/PlistFile.bundle`；
  - `unable to find session module 'PlistFile'`；
  - `Configuration for '/Local' is invalid, unable to locate function 'odm_create_connection'`；
  - **`No modules for /System/Library/OpenDirectory/Configurations/Local.plist - aborting`**。
- 结论：上一轮在 `_update_nodeconfig_from_config` 见到的 `os_log` 后 abort 是配置校验结果，
  真正的触发源是 OpenDirectory 模块 bundle 未加载。与 securityd 的 csparser -50 完全同类。
- `Local.plist` 实际 `modules.session`/`authentication` 只引用 `PlistFile`
  （path=`/var/db/dslocal/nodes/`）；`SystemCache` 是 opendirectoryd 的全局 cache module，
  启动时固定加载（日志 “Loaded bundle at path .../SystemCache.bundle”）。

## 2. 修复：OpenDirectory Modules 30 个 CDHash 加 trustcache

```bash
find /var/mnt/rootfs/System/Library/OpenDirectory/Modules -type f |
while IFS= read -r f; do
  ldid -h "$f" 2>/dev/null | sed -n 's/^CDHash=//p'
done | sort -u > /var/mobile/r55_od_hashes.txt    # 30 unique
while IFS= read -r h; do jbctl trustcache add "$h"; done < /var/mobile/r55_od_hashes.txt
```

- 15 个 Module bundle 的 `Contents/MacOS/*` 都是 x86_64+arm64e；共 30 个 CDHash；
  `jbctl_add_success=30 fail=0`；清单保存在 `evidence/round55_od_hashes.txt`。
- 只加当前 boot trustcache，没有改任何模块/配置/系统文件。

修复后同一启动命令（`round55_od_after_trust.sh`）日志推进为：
`Loaded bundle at path '/System/Library/OpenDirectory/Modules/SystemCache.bundle'` 及
`PlistFile.bundle`，随后注册了 `com.apple.system.opendirectoryd.libinfo/_membership`
等大量 RPC/服务；不再出现 `No modules ... aborting` / `_update_nodeconfig_from_config` abort。
但进程随后 `Bad system call: 12`，rc **140**。

## 3. 新崩溃：SIGSYS at `__identitysvc`（SystemCache kauth listener）

`opendirectoryd-2026-12-25-213827.ips`（21:38:27，较 `213802.ips` 是 trust 后的新报告）：

```
exception: EXC_CRASH, signal SIGSYS (not SIGABRT)
__identitysvc                              libsystem_kernel.dylib +0xe140
___kernel_kauth_listener_block_invoke_2    SystemCache +0x22888
_dispatch_call_block_and_release           libdispatch
_dispatch_worker_thread2 / start_wqthread
```

- 旧报告 `213802.ips` 仍是修复前 21:38:01 的 `_update_nodeconfig_from_config+1892` abort。
- 新报告说明 SystemCache 模块里的 kernel kauth listener 起线程，调用
  `__identitysvc`（macOS 私有 kauth/identity syscall）；iPadOS 16.3.1 内核不提供它，
  被 SIGSYS 杀死。**这不是 dlopen/签名问题，trustcache 无法解决。**
- stderr 没有额外 fatal 文案，最后几条是 SystemCache 注册 `kauth_map_identifier`/
  `kauth_membership_check` RPC 与 trigger，随即进程被 SIGSYS 终止。

## 4. 尝试用 OD_DEBUG_MODE 绕过（失败）

- `SystemCache` 有字符串 `debug daemon running will not register for Kernel Identity Service
  requests`；opendirectoryd 有 `Running in debug mode. Set environment variable OD_DEBUG_MODE
  to access this daemon.`，以及 `OD_DEBUG_MODULE_DIR`。
- 试 `OD_DEBUG_MODE=1` 启动 opendirectoryd，仍然 rc140 SIGSYS；日志里没有任何
  `_debug` 服务名（如 `com.apple.system.opendirectoryd.libinfo_debug`），也没有 debug banner。
  静态字符串/反汇编和外部同源笔记都提示：`OD_DEBUG_MODE` 是客户端访问 debug 服务的门槛，
  `_od_debug_mode` 内部标志不会仅因该环境变量而置 1，故不能靠它绕过 kauth。
- 没有直接运行 `dscl` 配合 debug daemon，因为它没能保持运行；没有改任何配置/二进制。

## 5. 回滚 / 重启后重现 / 证据

- 本轮持久文件变更：**无**。只加 30 个 OpenDirectory module CDHash 的 trustcache（当前 boot）。
  重启后 trustcache 清空，若要继续该路线，先运行 `round55_od_modules_trust_add.sh`
  （或逐个加 `round55_od_hashes.txt` 中的 30 个 hash）。此时仍会在 SystemCache kauth 处
  SIGSYS，直到二进制级绕过该 listener。
- 本轮多次直接运行 opendirectoryd（都退出：旧 abort 或 SIGSYS），没有留进程；没有动
  SpringBoard/RunningBoard，没有 respring/重启；安全上下文恢复正常，dscl 仍 rc70。
- 证据 `padmac-tcc-fix/evidence/round55_*`：
  `od_current_state.txt`（含一个误用 chroot timeout 的 rc127 基线；正确 rc70 见
  `dscl_and_od_stderr.txt`）、`dscl_and_od_stderr.txt`、`od_full_log.txt`、
  `od_modules_trust_add.txt`、`od_after_trust.txt`、`od_after.log`、`od_latest_list.txt`、
  `opendirectoryd-2026-12-25-213827.ips`、`opendirectoryd-2026-12-25-213802.ips`、
  `od_debug_start.txt`、`od_debug.log`、`od_config_read.txt`、`od_hashes.txt`、
  `od_debug_mode_xrefs.txt`、`local.plist`。
- 脚本在 `scripts/opendirectoryd/`（`round55_od_modules_trust_add.sh`、
  `round55_od_after_trust.sh`、`round55_od_full_log.sh`、`round55_dscl_and_od_stderr.sh` 等）。
- 下一步：在隔离副本上 patch/禁用 SystemCache 的 `register_kauth_types`/kauth listener，
  或用 DYLD interpose 让 `__identitysvc` 返回 ENOSYS/EOPNOTSUPP 后看模块是否降级继续；
  然后才可能让 opendirectoryd 常驻并用 launchd wrapper 注册 MachServices，再验证 `dscl`。
