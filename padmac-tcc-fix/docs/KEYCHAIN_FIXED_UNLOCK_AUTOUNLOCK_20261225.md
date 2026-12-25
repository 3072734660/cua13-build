# Keychain 写入修复：解锁既有 login keychain + 常驻自动解锁（round 88–98，2026-12-25）

**已修好并持续验证：** legacy 文件型 login keychain 的写、读、删均成功：
`security add-generic-password ...` rc0 → `find-generic-password -w` 返回临时值 → 
`delete-generic-password` rc0。安全锁定后写入确实回到 rc152；加载新自动解锁 job 后恢复 rc0。
当前 boot 的安全锁定/SIGKILL 恢复也已实测。没有重启、respring，也未触碰
SpringBoard/RunningBoard；SpringBoard PID 始终 84802，uptime 15 天。

## 1. 根因修正：最后一块是 login keychain 被锁，不是仍缺 Aqua session

此前 round52 修好 securityd 的 csparser SIGABRT 后，把 add 的 **-60008
`errAuthorizationInternal`** 直接解释为“没有 Aqua/GUI security session”。round88 用原生
arm64e C API 复测后，证据更精确：

- `AuthorizationCreate(default)` → **0**；interactive/extend/preauth → **0**。
- `SecKeychainCopyDefault` → **0**；`SecKeychainOpen(explicit)` → **0**。
- `SecKeychainGetStatus(explicit)` → **0，状态 0x2**。状态位含义为
  `kSecReadPermStatus=2`，即 **read-only / locked，尚未解锁写入**。
- `SecKeychainAddGenericPassword(explicit)` → -60008；legacy `SecItemAdd` → -60008。
- 因此 round53 用 no-password unlock 得到 -50、以及后来 add 的 -60008，不能证明“无 Aqua
  session 不可修”。当时 / 或后续 securityd 启动后，真正的最后 blocker 是
  `/Users/root/Library/Keychains/login.keychain-db` **处于 locked 状态**。

该 login keychain 是早期本机专用测试 keychain，已知本机密码 `macpad-local`（round2 文档
已记录，不是用户 Apple ID 密码，不涉及外部凭据）。此前测试过空密码和新建 keychain，
没有在 csparser 修复后用这个已有密码解锁。

## 2. 解锁后实测（round89–91）

在默认 chroot（新进程）执行：

1. `security unlock-keychain -p <本机测试密码> /Users/root/Library/Keychains/login.keychain-db`
   → **rc0**；`security show-keychain-info` → **rc0**。
2. `security add-generic-password -A -s cua13.r89.unlockprobe -a cua13-r89 -w ... <keychain>`
   → **rc0**。
3. `security find-generic-password -s ... -a ... -w <keychain>` → **rc0**，返回测试临时值。
4. `security delete-generic-password -s ... -a ... <keychain>` → **rc0**，输出
   “password has been deleted.”；再次 find → rc44。
5. 新 SSH / 新 chroot 进程重复 add/find/delete 仍 rc0；`security list-keychains` 也从先前
   失败变为 rc0，列出 login.keychain-db、`/private/var/root/.../System.keychain-db`、
   `/Library/Keychains/System.keychain`。
6. `security set-keychain-settings <keychain>` → rc0，把原
   `lock-on-sleep timeout=300s` 改为 **`no-timeout`**；之后写入仍 rc0。该设置会写入
   keychain，securityd 重启不丢。

round91 在改设置前把解锁后的干净 keychain 复制到设备私有备份
`/var/jb/var/mobile/macpad_compatfix_20261220/backup/login.keychain-db.r89-unlocked-clean`
（不放入 git，不打印密码）。原始 login keychain 的密码/文件未被替换，只做了解锁、
设置 no-timeout、写入并删除 10 组 `cua13.rxx.*` 临时条目；未留下测试密码条目。

## 3. 自动解锁与 securityd 故障恢复（round92–98）

securityd 重启会清掉内存里的 keychain 解锁状态，因此增加了一个范围很窄的常驻监控：

- helper（chroot 内）：`/usr/local/libexec/macws-keychain/unlock_login.sh`，root:wheel 0600。
  每 30 秒运行一次 `security unlock-keychain -p <本机测试密码>
  /Users/root/Library/Keychains/login.keychain-db`，成功后记录 `ready ... no-timeout`，
  失败重试；密码只在 root-only helper 中，不打印。
- launchd job：`com.macwsguide.keychain-unlock`，plist 在
  `/var/jb/usr/macOS/gui-launchd/com.macwsguide.keychain-unlock.plist`。`RunAtLoad=true`、
  `KeepAlive=true`，经 `launchdchrootexec` 用 chroot `/bin/bash` 执行 helper；日志
  `/var/jb/var/mobile/macws-keychain-unlock.log`。常驻的是 30 秒循环的 bash，正常运行时
  launchd 显示 `state=running`、runs=1、never exited。
- 当前 boot 已手动加载该 job（PID 35874，0.0% CPU 量级）。同时持久修改了启动脚本
  `/var/jb/usr/macOS/bin/macos_gui.sh`：在 `launchctl load "$SECURITYD_PLIST"` 之后加载
  这个 job。`cleanup_macos` 本来就会整体 unload `$GUI_LAUNCHD_DIR`，所以正常停止/重启
  GUI stack 时监控随组退出，不残留孤儿。
  - 修改前 sha256：`c8d6922d962a23d85b70afa0c477e4a27c0b477c8b2d958fa72dc8db8dc59c3d`
    （设备备份 `/var/jb/var/mobile/macpad_compatfix_20261220/backup/macos_gui.sh.before-keychain-autounlock-r92`）。
  - 最终 sha256：`2f0bca2f370fc9febecd1d9631f063b636afd3be69a7b83778b5f160d80d7de6`；
    `bash -n` rc0。仓库 `scripts/keychain/round92_macos_gui_keychain_unlock.patch` 是相对
    原脚本的完整差异（两处：plist 路径常量、securityd 加载后的 load 块）。

### 3.1 手动锁定 → job 自动恢复（round93/96）

- 先将 keychain `security lock-keychain`：立即写临时条目 **rc152**，show-info rc152（与旧症状一致）。
- 加载 job 后 4 秒内：`launchctl list` 行为 `- 0 com.macwsguide.keychain-unlock`；
  helper 日志为 `ready attempt=1 info=... no-timeout`。
- 随后新 chroot 进程 add rc0 → find 返回 `r93-temp-pass` → delete rc0。无需人工 unlock。
- launchd `print`：`run interval = 60 seconds` 的一次性版本在 round97 前已替换；最终版本
  去掉 StartInterval，换成 KeepAlive 常驻循环（round96 日志有 `state=running`）。

### 3.2 周期监控与 securityd SIGKILL 恢复（round97/98）

- round97 等待期间日志 22:36:17 → 22:36:51 再次 `ready`，确认循环会自动重试/解锁。
  `kill -TERM 26014` 未使 Ventura securityd 退出（PID 未变，TERM 被忽略）；这不是失败。
- round98 对仅有的 macOS `/usr/sbin/securityd -i`（PID 26014）发 **SIGKILL**：launchctl 立即
  显示 job 为 `-9`、进程消失；宿主 iPadOS `/usr/libexec/securityd` PID 6640 未动。
- 约 23 秒后，监控循环调用 `security unlock-keychain` 触发按需重启：新 macOS
  securityd PID **36820**、状态 running；日志 22:38:29 再次 `ready attempt=1 ... no-timeout`。
- 新进程随后 add rc0、find 返回 `r98-temp-pass`、delete rc0；uptime 15 天 3:12、
  SpringBoard 仍 **84802**。证明 securityd 异常退出后无需手工操作即可自动恢复 keychain 解锁。

## 4. 仍未关闭的边界

- **Data Protection Keychain（现代 SecItem）**：round88 在解锁前用
  `kSecUseDataProtectionKeychain=true` 的 `SecItemAdd/CopyMatching` 得 **-25291**
  “No keychain is available”；它以 iOS/modern keychain 路径运行，与 legacy 文件型
  login keychain 是不同后端。本轮修复的是 Objective 所需的 legacy `security` CLI /
  `SecKeychain*` 写入、读取与删除；尚未让 DP keychain 可用。
- 自动解锁依赖本机专用测试密码；若以后修改该 login keychain 密码，须同步更新 root-only
  helper，否则监控会报错重试而不会绕过密码。没有引入 Apple ID 密码或用户真实秘密。
- 首次安全解锁后，当前 boot 的解锁、no-timeout 设置和常驻 job 已验证；下次完整设备重启后
  依赖 patched `macos_gui.sh` 在加载 securityd 后加载同一 job。由于本任务明确禁止重启，
  没有做真实重启验收；安全锁定与 securityd 崩溃恢复已覆盖重启后要走的机制。
- trustcache、其他 daemon 的易失性仍按 README 记录处理；本次未改其他 daemon 的启动顺序。

## 5. 回滚

1. `sudo launchctl unload /var/jb/usr/macOS/gui-launchd/com.macwsguide.keychain-unlock.plist`
   （应先卸 job，避免它再次解锁）。
2. `sudo cp -p /var/jb/var/mobile/macpad_compatfix_20261220/backup/macos_gui.sh.before-keychain-autounlock-r92 /var/jb/usr/macOS/bin/macos_gui.sh`
   （恢复原启动脚本；删/保留 helper 与 plist 均可，不加载即不生效）。
3. 想恢复旧锁定策略：解锁状态下 `security set-keychain-settings -l -t 300
   /Users/root/Library/Keychains/login.keychain-db`；想立即锁回：`security lock-keychain ...`。
   若需完整恢复 keychain 文件前状态，可使用设备私有备份（仅本地，不入 git）。
4. 回滚只需卸载新 job与恢复启动脚本，不需要动 securityd/其他 daemon/trustcache。

## 6. 证据与脚本

- 证据（仓库 `padmac-tcc-fix/evidence/`）：
  `round88_keychain_paths_run.txt`（API 分支与 GetStatus=0x2）、
  `round89_keychain_unlock_known_password.txt`（解锁+add/find/delete rc0）、
  `round90_keychain_persistence_and_settings.txt`（新进程持久、list-keychains rc0、设置帮助）、
  `round91_keychain_settings_persist.txt`（no-timeout、无残留条目）、
  `round92_install_keychain_autounlock.txt`、`round93_keychain_autounlock_test.txt`、
  `round94_keychain_timer_state*.txt`、`round95_keychain_unlock_job_print.txt`、
  `round96_install_resident_unlock.txt`、`round97_unlock_monitor_restart_test.txt`、
  `round98_securityd_sigkill_recovery.txt`、`round99_refresh_macos_gui.txt`。
- 脚本（`scripts/keychain/`）：`round88_keychain_paths_probe.c`、
  `round88_keychain_paths_run.sh`、`round89_keychain_unlock_known_password.sh`、
  `round90_keychain_persistence_and_settings.sh`、`round91_keychain_settings_persist.sh`、
  `round92_macws_keychain_unlock.sh`、`round92_com.macwsguide.keychain-unlock.plist`、
  `round92_install_keychain_autounlock.sh`、
  `round92_macos_gui_keychain_unlock.patch`、`round96_install_resident_unlock.sh`、
  `round97_unlock_monitor_restart_test.sh`、`round98_securityd_sigkill_recovery.sh`、
  `round99_refresh_macos_gui.sh`。
