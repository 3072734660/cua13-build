# Keychain 剩余错误定位到授权会话层（-60008），Aqua 会话注入不可用（2026-12-25）

**本轮结论（未完成 Keychain 写）：** csparser trustcache 修复后，securityd 已不再 SIGABRT/挂死。
继续用原生命令和原生 arm64e API 缩小，确认当前失败不是 Keychain 锁/文件损坏，而是
`SecKeychainAddGenericPassword` 返回 **-60008 `errAuthorizationInternal`**（`security` CLI
显示为 rc152 “Unable to obtain authorization for this operation.”）。这个错误在 macOS
上典型对应“调用进程不在 Aqua/GUI 安全会话”，与 padmac chroot 后台上下文、宿主 iOS 无
user domain、macOS launchctl `asuser` EPERM、`bsexec` 不可用的探测结果一致。还没有找到
把 Keychain 调用送进 GUI 安全会话的可靠途径；本轮没有改持久文件。

## 1. 起点与上一轮修复后的状态

上一轮 [SECURITYD_CSPARSER_TRUSTCACHE_20261225.md](SECURITYD_CSPARSER_TRUSTCACHE_20261225.md)
已把 `Security.framework/.../PlugIns/csparser.bundle` 的两个 CDHash
`6d6f72d8…`、`982017eb…` 加入当前 boot 的 trustcache，使
`SecRequirementCreateWithString("anchor apple")` 从 `-50` 变为 `0`，并使 securityd 的
`dispatch_once` 初始化不再 abort。当前 securityd 是正常重启的 PID 6640（运行中），
trustd 84898；无新 `securityd-*.ips`（最新仍 2026-12-24 00:24）。

原 `security add-generic-password` 从“超时挂死 + securityd SIGABRT”变为立即返回 rc152：
`SecKeychainItemCreateFromContent (<default>): Unable to obtain authorization for this
operation.`。本轮要回答：rc152 到底是什么、能否在这个环境内绕过。

## 2. 原生 arm64e API 诊断：精确 OSStatus

写了 `scripts/keychain/round53_kc_api_test.c`（AppleClang 14、`-arch arm64e`、
`-framework Security`，不打印 UI，只调 API）。实测输出（`round53_kc_api_test.txt`）：

```
open status=0 (0x00000000)            kc=0x14b212460          # SecKeychainOpen(path)
getstatus status=-50 (0xffffffce)      keychain_status=0x0    # SecKeychainGetStatus
copysettings status=-50 (0xffffffce)                          # SecKeychainCopySettings
settings version=1 lockOnSleep=0 useLockInterval=0 lockInterval=0
unlock_nopass status=-50 (0xffffffce)                         # SecKeychainUnlock(kc,0,NULL,false)
add status=-60008 (0xffff1598)         item=0x0                # SecKeychainAddGenericPassword
find status=-25300 (0xffff9d2c)       find_len=0 found=0x0   # SecKeychainFindGenericPassword
```

- `SecKeychainOpen` 成功（文件存在且格式能识别），但 GetStatus/CopySettings/Unlock 都
  `-50 errSecParam`，所以 `security show-keychain-info`/`unlock-keychain` 的 CLI 报的
  “One or more parameters passed to a function were not valid” 是这些 API 的返回值。
- Add 的 OSStatus 是 **-60008 `errAuthorizationInternal`**（不是 -25293 密码错，也不是
  -25300 not found；CLI 的 rc152 只是错误映射）。Find 是 -25300，符合此前没有该测试项。
- 这排除了“Keychain 密码不对/锁住”的解释：连无密码 `SecKeychainUnlock` 都先在
  GetStatus/Unlock 就被 -50 挡回；写操作则独立以授权内部错误失败。
- 此前一轮为确认 csparser 修复曾失败地试过 `security create-keychain`（`.keychain-db`、
  `.keychain`，用户目录和 `/private/tmp`）→ rc206，文件未创建；`login.keychain-db` 未改动。
- 只读查看 `login.keychain-db` 头为 `kych`（Apple keychain 二进制格式，不是 SQLite；SQLite
  读它报 “file is not a database” 是预期，不是损坏证据）。

## 3. 为什么判断是 Aqua/GUI 安全会话缺失

### 3.1 错误码语义

`-60008 errAuthorizationInternal` / “Unable to obtain authorization for this operation”
在 macOS 的常见场景是：进程在一个没有 GUI login/Aqua security session 的上下文（SSH、后台
daemon、agent）调用需要授权的 Keychain API，Security Authorization 子系统无法建立/服务
授权会话。同类的 macOS 报告区分了这个 **-60008** 与“User interaction is not allowed.”/
“The specified item could not be found.”，并指出 -60008 不是锁或损坏，而是 authorization
session 失败。本轮未改系统 Authorization 配置。

### 3.2 padmac 的进程/域探测（只读）

- iPad 宿主 `ps -A -o pid=,comm=` 只看到 SpringBoard PID 84802、MacWSHost（6247、91773）
  和 macwshostd（84829），**看不到 Dock.app / WindowServer / loginwindow**；chroot 内
  `ps`/`pgrep` 也没有列出它们。宿主/ chroot 的 macOS GUI 进程不在标准宿主进程表。
- 宿主 `/var/jb/usr/bin/launchctl help` 明确写 `User domains do not exist on iOS.`；
  `sudo -n launchctl asuser 501 /usr/bin/id` 与 `asuser 0 /usr/bin/id` 都 **rc45、0 字节
  输出**（不是成功执行）。`bsexec 6247 /usr/bin/id`（MacWSHost PID）同样 rc45 0 字节。
- 之前 round47 在 chroot 用 macOS launchctl `asuser 0/501 /usr/bin/osascript` 返回
  `Failed to get user context: 1: Operation not permitted`。
- 本轮再试 chroot 内 macOS launchctl `bsexec 6247 /usr/bin/id` → 子进程
  `Trace/BPT trap: 5` rc133（没得到 id 输出）；同命令 `launchctl managerpid` 返回 `1`
  （即该 launchctl 看到的 manager 是 pid1 的 launchd，不是 Aqua 会话 manager）。
- 宿主 `ps -A -o pid=,command=` 的 MacWSHost 是 Visual Studio Code App 的 host；`pgrep`
  chroot 找不到 macOS Dock/WindowServer，不能证明存在可直接 `bsexec` 的 GUI bootstrap。
- 结果：**当前可用工具里没有一个能把 `security`/API 调用送进正常 Aqua 安全会话**。
  -60008 与这一环境形成一致证据链；但“Aqua 安全会话缺失是唯一根因”仍不是通过
  debugger 断点直接证明，故标为高度可能而非 100% 确认。

## 4. 本轮试过但未解决/不采纳的路线

- `security add-generic-password -A -a … -s … -w … /Users/root/.../login.keychain-db`：
  rc152 / -60008，`-A`（allow-any-app）不改变授权会话错误。
- `security unlock-keychain -p ""` → rc206；`show-keychain-info` → rc206（与 API -50 对应）。
- `security create-keychain` 到 `/private/tmp` 或 `/Users/root/Library/Keychains`、后缀
  `.keychain-db` 或 `.keychain`：rc206，未创建任何文件；没有把坏文件留在系统里。
- 宿主 launchctl `asuser`/`bsexec` rc45；chroot macOS launchctl `asuser` EPERM、`bsexec`
  SIGTRAP（临时诊断进程退出，无系统进程被停）。
- 没有重启/respring，没有 kill SpringBoard/RunningBoard；securityd 仍是上一轮正常
  `launchctl start` 的 PID 6640、trustd 84898。本轮对 Keychain 文件未写。

## 5. 下一步建议

1. 真正需要验证授权会话理论：在可访问的 GUI/Aqua 会话中跑同一
   `round53_kc_api_test_e`（或 `security add-generic-password`）。如果同进程内返回 0，即可
   判定只差会话；否则继续查 AuthorizationServices/securityd 内部。
2. 从 macOS 13.4 的 `securityd`/`Security.framework` 源码或反汇编跟 -60008 的返回点，
   检查它期待 authd/AuthorizationServices/security host；需要对 RPC/session 建链。
3. 不再把 -60008 当作 keychain 锁、密码或 csparser 问题；不要继续无超时地重复
   `security add-generic-password`。当前调用会快速返回请求错误，不会 crash securityd。
4. 重启后 trustcache 丢失时，仍需先按上一轮文档加 csparser 的两个 CDHash，否则会回到旧
   SIGABRT。

## 6. 证据

`padmac-tcc-fix/evidence/round53_*`：`round53_kc_api_test.txt`（OSStatus 主证据）、
`round53_kc_settings_header.txt`（SDK struct/版本常量）、`round53_launchctl_session_probe.txt`、
`round53_gui_processes.txt`、`round53_host_ps_names.txt`、`round53_host_bsexec.txt`、
`round53_bsexec_verify.txt`、`round53_chroot_bsexec.txt`。

脚本：`scripts/keychain/round53_kc_api_test.c`（编译并运行原生命令见
`round53_kc_api_test.sh`）、`round53_kc_settings_header.sh`、`round53_launchctl_session_probe.sh`、
`round53_host_bsexec.sh`、`round53_bsexec_verify.sh`、`round53_chroot_bsexec.sh` 等。
