# diskutil round 65：diskmanagementd 使用 bootstrap_check_in；debug 未打出失败文案（2026-12-25）

**仍没有修好 diskutil。** 本轮继续 round64 的 `[framework] Server not available`：
查 `diskmanagementd` 的字符串，发现它调用 `bootstrap_check_in` 并包含错误分支
`bootstrap_check_in did not provide a service port for diskmanagementd`；然后用
OS_ACTIVITY debug 跑 one-shot diskmanagementd，看是否能抓到 check-in 失败。

## 1. 服务名字符串

`round65_dm_service_strings.txt`（Python 扫 `/usr/libexec/diskmanagementd` 和
`/usr/libexec/diskarbitrationd`；`/System/Library/PrivateFrameworks/DiskManagement.framework`
不存在，实际路径未找到）：

- diskmanagementd 含：
  - `com.apple.diskmanagementd`（Mach service 名）
  - `bootstrap_check_in did not provide a service port for diskmanagementd`
  - `bootstrap_check_in: kr=%d=%s`、`_bootstrap_check_in`、`_bootstrap_look_up`
  - 大量 `com.apple.diskmanagement...` 只是 domain/日志/文件名字符串，不是 Mach 服务名。
- diskarbitrationd 含：`com.apple.DiskArbitration.diskarbitrationd`、`com.apple.diskarbitrationd`
  （我们 wrapper 的 MachService `com.apple.macosbooter.DiskArbitration.diskarbitrationd`
  属于另一个 macosbooter 名字，但 diskarb 已能驱动 mds，暂不动）。
- 这支持 `Server not available` 来自 client lookup 不到 `com.apple.diskmanagementd`；
  可能 daemon 的 bootstrap_check_in 未拿到 service port，或客户端在另一个 bootstrap。

## 2. one-shot debug diskmanagementd

`round65_dm_debug_run.sh`：从原 `round31_diskmanagementd.plist` 建临时 variant
（KeepAlive=false + OS_ACTIVITY_DT_MODE=YES + OS_ACTIVITY_MODE=debug），备份原 plist、
load，2 秒后：

- launchctl: **21590 0 com.macwsguide.macos-diskmanagementd**；
  ps 有 `/usr/libexec/diskmanagementd` 21590；mds 20596 / mds_stores 20636 /
  diskarbitrationd 20285 全部仍在（没有回归）。
- **stderr 只有 162 B / 2 行**：
  ```
  [launchdchrootexec] target=/usr/libexec/diskmanagementd arch=arm64e insert=/usr/local/lib/libmachook.dylib
  launchd service = com.macwsguide.macos-diskmanagementd
  ```
  **没有任何 bootstrap_check_in / error / failed / denied / port 的日志**。
- 因此 `bootstrap_check_in did not provide…` 文案存在但本次未触发；无法据此断定是
  显式 check-in 失败。可能错误走 os_log 但未输出，或 check_in 成功但客户端 namespace 不同
  （同 round64 的 `diskutil` OS_ACTIVITY 只给 `[framework] Server not available`）。
- 之后 unload debug job 并恢复原 plist（原始 KeepAlive=true 的
  `/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist`）。
- 当前 loaded 回到 round63 状态：diskarb 20285、mds 20596、mds_stores 20636、
  opendirectoryd 13943；diskmanagementd 未 loaded。无新 trustcache、无系统文件修改。

## 3. 下一步

- 用 `lsmp`/`launchctl print` 查 diskmanagementd 的 bootstrap port 与 `com.apple.diskmanagementd`
  是否在 launchd 的 service 表；比较工作正常的 opendirectoryd wrapper（同样自定义 label，
  MachServices 被 dscl 看到）和 diskmanagementd wrapper 的差别。
- 如果 `launchctl print` 显示 job 在 user/foreground 域而不是 system domain（round64 的 print
  警告 “Please switch to user/foreground/…”），尝试把 wrapper 放正确 domain 或调整
  `launchctl bootstrap`；这可能是 client（sudo run_bash）不受系统服务的原因。

证据：`padmac-tcc-fix/evidence/round65_*`；脚本在 `scripts/diskutil/round65_*`。
