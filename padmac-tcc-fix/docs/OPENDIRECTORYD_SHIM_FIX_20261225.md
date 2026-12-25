# dscl / dscacheutil 修好：opendirectoryd 的 SystemCache kauth SIGSYS 用 arm64e interpose shim 绕过（2026-12-25）

**结论：dscl 和 dscacheutil 现在可用。** 承接上一轮把 OpenDirectory module bundle 加
trustcache（解决 `No modules ... aborting`）之后，剩下的阻塞是 SystemCache 的 kernel kauth
listener 调 iPadOS 不支持的 `__identitysvc` 被 SIGSYS 杀死。本轮构造一个 arm64e interpose
小库（DYLD interpose `__identitysvc`，把该后台 helper 线程安静阻塞），通过由
launchdchrootexec 启动的 LaunchDaemon wrapper（保留原 7 个 MachServices）运行
opendirectoryd。实测：

```
launchctl list: 13943  0  com.macwsguide.macos-opendirectoryd
ps: 13943 /usr/libexec/opendirectoryd
dscl . -list /Users            rc0, 117 行 / 1272 B, stderr 0
dscl . -list /Groups           rc0, 145 行 / 1605 B, stderr 0
dscl . -read /Users/root ...   rc0 (NFSHomeDirectory=/var/root, UniqueID=0 …)
dscacheutil -q user            rc0, 936 行 / 13266 B, stderr 0
id root                        rc0
```

没有重启/respring，没有动 SpringBoard/RunningBoard；uptime 仍 15 天，SpringBoard PID
仍 84802，securityd 仍 6640。实现需要临时/持久文件、一个当前 boot 的 trustcache hash 和
一个 LaunchDaemon wrapper，见下；不改 macOS 系统二进制或原 plist。

## 1. 起点：trust 之后的 SIGSYS

上一轮 `OPENDIRECTORYD_MODULE_TRUST_SIGSYS_20261225.md`：给 15 个 OpenDirectory Modules 的
30 个 CDHash 加 trustcache 后，opendirectoryd 已能过旧 `No modules ... aborting`，但在
SystemCache `___kernel_kauth_listener_block_invoke_2` 调 `__identitysvc` 时 SIGSYS rc140
（`opendirectoryd-2026-12-25-213827.ips`）。本轮先修这一层。

## 2. 原生 interpose shim 的两版

`round56_identitysvc_shim.c`（AppleClang 14、`-arch arm64e -dynamiclib`），在
`__DATA,__interpose` 里把 `padmac_identitysvc` 替到 libsystem_kernel 的 `__identitysvc`。
先 ad-hoc `codesign --force --sign -`，CDHash 加 trustcache，然后用
`DYLD_INSERT_LIBRARIES=/private/tmp/libod_identitysvc_shim.dylib:$DYLD_INSERT_LIBRARIES`
（保留 helper 已注入的 libmachook）直接起 opendirectoryd。

- **v1：返回 -1/ENOSYS**。interpose 生效（stderr `[padmac-shim] loaded`，系统
  `Fatal error registering for Kernel identity service requests - [78: Function not implemented]`），
  进程 3 秒后 ALIVE；但 SystemCache 在错误分支里**紧循环重试**，3 秒写出 313 MB stderr
  （`round56_log_size_check.txt`）。不可接受，已删该临时 log 并改 shim。
- **v2：在 replacement 里 `for (;;) sleep(3600);`**（安静阻塞该 SystemCache 后台线程，
  不返回错误）。重建/重签后 CDHash **`8b31d7ee710fe2fad6c906fbae45c0e394165423`** 入
  trustcache；直接运行 3 秒仍 ALIVE，日志显示完成 cache/模块/trigger 初始化，stderr 不再
  重试风暴（`round56_test_identitysvc_shim_v2.txt`）。

直接启动的进程虽然健康（`round56_test_shim_dscl.txt` 中 PID 12961 存活、dscl 不认），
但同 bootstrap 的 dscl 仍立即 rc70，因为没通过 launchd 注册 MachServices。于是做 wrapper。

## 3. LaunchDaemon wrapper：三个版本才把环境注入链走对

原 macOS opendirectoryd 的 7 个 MachServices 已抄到 wrapper（旧 round44 模板）：
`com.apple.opendirectoryd.osWatchdog`、`com.apple.private.opendirectoryd.rpc`、
`com.apple.system.DirectoryService.libinfo_v1`、`...membership_v1`、
`com.apple.system.opendirectoryd.api`、`...libinfo`、`...membership`。

- **v1（plist 的 EnvironmentVariables 里写 DYLD_INSERT_LIBRARIES）失败**：
  launchdchrootexec 自己会注入 libmachook，覆盖了 plist 的环境变量。job 退出状态 -12
  (SIGSYS)，err log 里 `padmac-shim` 计数 **0**。已 unload/删 plist（无残留）。
- **v2（ProgramArguments 直接指向 .sh 脚本）失败**：launchdchrootexec 只接受 Mach-O；
  非 Mach-O 时输出 `unknown target Mach-O subtype: ...; fallback arm64`，随后
  `posix_spawn: No such file or directory`。已 unload/删 plist。
- **v3（target 写 `/bin/bash`，下一个参数是 shim launcher 脚本）成功**：helper 识别
  `/bin/bash` 为 arm64e Mach-O 并注入 libmachook，bash 脚本再把 shim prepend 到
  `DYLD_INSERT_LIBRARIES` 然后 `exec /usr/libexec/opendirectoryd`（同一 PID 保持 launchd
  job/MachServices 归属）。设置 `RunAtLoad=true`, `KeepAlive=false`（避免任何崩溃风暴）。
  load 后新 PID 13502，存活；`dscl . -list /Users` 立刻 rc0 117 行、
  `dscacheutil -q user` rc0。日志 debug 打开时有 367K（只用来抓启动证据）。

## 4. 生产 v4：持久路径 + 去 debug 日志，并再次验证

v3 临时把 shim/launcher 放 `/private/tmp` 且开 `OS_ACTIVITY_DT_MODE=YES`。生产 v4：

- 持久文件（root:wheel，755）：
  - `/opt/local/libexec/macws-od/libod_identitysvc_shim.dylib`（68,352 B，
    CDHash `8b31d7ee710fe2fad6c906fbae45c0e394165423`，与已加 trustcache 的同一文件）
  - `/opt/local/libexec/macws-od/od_shim_launcher.sh`（381 B，内容见
    `scripts/opendirectoryd/round56_macws_od_launcher_final.sh`）：
    ```bash
    #!/bin/bash
    export DYLD_INSERT_LIBRARIES="/opt/local/libexec/macws-od/libod_identitysvc_shim.dylib:$DYLD_INSERT_LIBRARIES"
    exec /usr/libexec/opendirectoryd "$@"
    ```
- 持久 plist：`/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-opendirectoryd.plist`
  （1,588 B，root:wheel 644，来自 `round56_com.macwsguide.macos-opendirectoryd_v4.plist`）。
  ProgramArguments = `launchdchrootexec 0 0 /var/mnt/rootfs /bin/bash
  /opt/local/libexec/macws-od/od_shim_launcher.sh`；EnvironmentVariables 仅保留
  `__CF_USER_TEXT_ENCODING`、`__CFPREFERENCES_AVOID_DAEMON`（去掉 debug DYLD/OS_ACTIVITY）；
  StandardErrorPath = `/var/jb/var/mobile/com.macwsguide.macos-opendirectoryd.err`。
- 先 `launchctl unload` v3（旧 PID 13502），把旧 plist 备份到
  `/var/mobile/round56_od_wrapper_v3_loaded.plist`，再 load v4。**新 PID 13943**，err 只有
  3 行 / 163 B（helper、service、`[padmac-shim] loaded`），不再有 debug 日志。重跑
  `round56_dscl_verify.sh` / `_v4.txt` 全部通过：
  - Users 117 行、Groups 145 行、dscacheutil user 936 行；
  - `dscl . -read /Users/root RecordName UniqueID PrimaryGroupID NFSHomeDirectory` rc0；
  - `id root` 输出正常的 groups=0,1,2,3,4,5,8,9,20,29,80。
  - 运行期间 PID 13943 不变，没有新 opendirectoryd .ips（最新仍是 v3 前 21:45 的失败尝试）。

## 5. 现状、风险与重启/回滚

- 当前运行态：launchctl PID 13943，`ps /usr/libexec/opendirectoryd` PID 13943，wrapper
  loaded；没有 dscl 残留；SpringBoard 84802 / securityd 6640 / uptime 15 天未变。
- 依赖：trustcache 里仍有上一轮 30 个 OpenDirectory module CDHash + shim
  `8b31…`（还残留 v1 的 `ca422…`、更早的 `6d6f…`，均 harmless）。**trustcache 重启丢失**，
  重启后先为 15 个 modules 与 shim 重新 `jbctl trustcache add`（脚本
  `round55_od_modules_trust_add.sh` + shim hash 一行），再 `launchctl load` 该 plist；
  不重加 trust 时 job 会在下次 load 后失败，dscl 回到 rc70，需手动重启 job。
  未做真实 reboot 验证（任务禁止重启）。
- 风险/边界：shim 拦截的是 macOS 私有 `__identitysvc` kauth/identity 接口，SystemCache 的
  该后台 worker 被永久 park；这是给 iPadOS 内核没有 kauth 做的兼容绕过，可能影响依赖内核
  identity 事件的 SystemCache 高级功能（本轮验证的是 dscl 名称/记录读取和 dscacheutil 枚举，
  未测 dscl 写操作、未逐个测所有目录服务）。没有改系统文件；如果不需要，可回滚。
- 回滚：`sudo -n launchctl unload /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-opendirectoryd.plist`，
  删除该 plist 与 `/opt/local/libexec/macws-od/`（原 macOS 无此 wrapper；删后 dscl 恢复旧
  rc70 行为）。旧 v3 plist 备份在 `/var/mobile/round56_od_wrapper_v3_loaded.plist` 可临时恢复。
- 证据（`padmac-tcc-fix/evidence/`）：`round56_build_identitysvc_shim.txt`、
  `_v2.txt`、`round56_test_identitysvc_shim.txt`、`_v2.txt`、`round56_test_shim_dscl.txt`、
  `round56_log_size_check.txt`、`round56_load_od_shim_wrapper.txt`、`round56_unload_od_wrapper.txt`、
  `round56_load_od_shim_wrapper_v2.txt`、`round56_load_od_shim_wrapper_v3.txt`、
  `round56_install_persistent_files.txt`、`round56_place_launcher.txt`、
  `round56_reload_od_v4.txt`、`round56_dscl_verify.txt`、`round56_dscl_verify_v4.txt`、
  `round56_final_state.txt`；plist 各版本在 evidence 也放有副本（见 repo 的
  `scripts/opendirectoryd/` 与 `evidence/round56_*`）。
- 关键脚本（`scripts/opendirectoryd/`）：`round56_identitysvc_shim.c`（shim 源）、
  `round56_build_identitysvc_shim.sh`、`round56_od_shim_launcher.sh`（v3 临时版本）、
  `round56_macws_od_launcher_final.sh`（v4 生产版本）、`round56_com...v4.plist`（生产 plist）、
  `round56_dscl_client.py`、`round56_reload_od_v4.sh`、`round56_dscl_verify.sh`、
  `round56_final_state.sh` 等。
