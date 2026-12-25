# Keychain/securityd SIGABRT 的根因：csparser.bundle 未进 trustcache（2026-12-25）

**进展：securityd 不再因 Keychain 写请求 SIGABRT/挂死。** 根因是
`Security.framework/.../PlugIns/csparser.bundle` 的 arm64e 代码签名不在 padmac 当前
trustcache 中，导致 `SecRequirementCreateWithString` 返回 `-50`，securityd 的全局初始化
按设计记录日志并 `abort()`。加入 csparser 的两个 CDHash 到 trustcache 后，独立 arm64e C
测试的 `SecRequirementCreateWithString("anchor apple")` 从 **-50 → 0**，`security add`
也不再阻塞、securityd PID 不变、无新 .ips。

**尚未完全修好 Keychain 写**：crash 修复后 `security add-generic-password` 立即返回
**rc 152** `SecKeychainItemCreateFromContent: Unable to obtain authorization for this
operation.`，find 仍 rc44（item not found）。这是下一步的授权层问题，不能把本条写成
“Keychain write fixed”。

## 1. 起点：上一轮留下的 securityd 栈和未被看的 `.ips`

之前（round 24/38/40）只看到 `security add-generic-password` 超时 → `securityd` 新崩溃：

```
__pthread_kill → pthread_kill → __abort → securityd+0x45008
→ _dispatch_client_callout → _dispatch_once_callout → securityd+0x44bf4
→ securityd+0x3ee90 → +0xf7f4 → ... → main
```

崩溃报告均在宿主 `/private/var/mobile/Library/Logs/CrashReporter/securityd-*.ips`；
最新记录仍是 2026-12-24 00:24（本轮修复后**没有**新增 securityd 崩溃报告）。
本轮把 `securityd +0x45008` 的返回地址回溯到具体指令：

- 在 `dyld_info -arch arm64e -fixups /usr/sbin/securityd` 中，`+0x45004` 的
  `bl 0x10009e160` 是 `__auth_stubs`；其 auth_got `0x1000bc9a0` 的 fixup 是
  **`libSystem.B.dylib/_abort`**。所以 `+0x45008` 是 `bl _abort` 的下一条指令。
- 此函数入口 `securityd+0x44dc0`（最后一个 `pacibsp` 与 abort 返回地址同函数）。反汇编与
  CFString 解码（`round52_securityd_abort_fn_{head,tail}.txt`）显示：它用五组
  `(CFString, out-ptr)` 调 `securityd+0x5abf0`，`cbnz w0`（非零）就进入 os_log 分支，
  最后 `str x8, [x9,#0x248]; bl _abort`。五条字符串分别是：
  - `anchor apple`（长度 12）
  - `anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.9]`（73）
  - Mac App Store 的 `…certificate 1[field...6.2.1] exists and certificate leaf[...6.1.25.1] exists`
  - internal TestFlight 的 `…(…6.1.25.1 exists or …6.1.25.2 exists)`
  - Developer ID 的 `…6.2.6…6.1.13 or …6.2.1…6.1.12 or …6.2.1…6.1.7`
- 这与路径上 `securityd` 在 `dispatch_once` 中初始化五个代码签名 requirement（用于
  Mac App Store/TestFlight/Developer ID 判断）一致。任意一个 requirement 编译失败就
  abort，而 `SecRequirementCreateWithString` 是本地 Security 框架的 requirement 编译器。

## 2. 独立复现 `SecRequirementCreateWithString`：-50（errSecParam）

设备本地编译最小 C（`round52_sec_req_test.c`，AppleClang 14 + SDK 13.3）：

```c
SecRequirementRef req = NULL; CFErrorRef err = NULL;
OSStatus st = SecRequirementCreateWithStringAndErrors(
    CFStringCreateWithCString(NULL, "anchor apple", kCFStringEncodingUTF8),
    kSecCSDefaultFlags, &err, &req);
```

- arm64 进程：`create_status=-50 req=0x0 err=...`；
  error description 为 `The operation couldn’t be completed. (OSStatus error -50.)`。
  Python ctypes 同样 -50（最初有一个四参数/三参数调用混淆，已在
  `round52_sec_req_test2.py` 用头文件签名修正，结论不变）。
- 交叉检查 SDK 头文件：`SecRequirementCreateWithString` 是 3 参数（text, flags, req*），
  `SecRequirementCreateWithStringAndErrors` 是 4 参数（text, flags, err*, req*）。

## 3. 不是“插件文件缺失”，而是 csparser 的签名没被信任

- `Security.framework/.../Versions/A/PlugIns/csparser.bundle` **存在**：
  `Contents/MacOS/csparser` 462,128 B，Mach-O universal **x86_64 + arm64e**；Info.plist
  `CFBundleIdentifier=com.apple.security.csparser`，version 3.0，SDK macosx13.4；
  `_CodeSignature/CodeResources` 齐全。父目录 PlugIns 再无其他 bundle。
- 在普通 arm64 Python 里 `ctypes.CDLL(csparser)` 失败：
  `fat file, but missing compatible architecture (have 'x86_64,arm64e', need 'arm64')`。
  这解释了 arm64 ctypes/C 测试的 -50 不能作为最终证据；于是又用
  `cc -arch arm64e` 编译 C 测试，仍是 -50（排除了测试进程架构导致 plugin 不能加载）。
- csparser 的 `ldid -h` 两个 slice CDHash（`ldid` 输出顺序未标 arch，两个都加）：
  `6d6f72d8ec47453066d8a577f841cc0a912130b9`、`982017ebe53dc643b351caac95a2bca94ce6ee2d`。
  原签名是 Apple Code Signing CA 链，payload 无任何修改。
- 把两个 CDHash `jbctl trustcache add`（均 rc0）后，**同一个 arm64e C 测试立刻**
  `CFString len=12 create_status=0 req=0x124a11e60 err=0x0`，`run_rc=0`。
  csparser 文件未改，默认 keychain 未改。这是 failure→success 的直接因果证据。

## 4. Keychain 写测试：从“挂死+abort”变为“立即 rc152”

`round52_keychain_write_test.txt`（先加 trustcache，不改文件）调用原命令：

```
security add-generic-password -s cua13.r52.test -a cua13-r52 -w r52-temp-password
```

- 返回不再挂起/超时（无 orphan 需要杀）：`security: SecKeychainItemCreateFromContent
  (<default>): Unable to obtain authorization for this operation.`，**ADD_RC=152**。
- `find-generic-password` rc44 `The specified item could not be found in the keychain.`；
  `delete-generic-password` rc44。
- 测试前后 securityd PID 84894 不变；没有新 securityd .ips（最新仍是 12-24 00:24）。
  **Keychain 写的挂死/securityd SIGABRT 根因已修复。**

### 4.1 为排除旧进程缓存，重启一次 securityd

- 用 `kill -TERM 84894` 后 launchd 列表变为 `- 0 com.apple.securityd`（正常退出不会像
  SIGABRT 那样自动重起）；随即 `sudo launchctl start com.apple.securityd` rc0，
  新 PID **6640** 运行，trustd 始终 84898 未动。
- 新进程重跑 add 仍 rc152、find 44、无崩溃、PID 6640 存活。因此在“新 securityd + 已信任
  csparser”条件下也仅到授权层。当前 6640 是正常运行的 securityd，不是遗留包装器。
- 本步只重启了 securityd/trustd 中的 securityd；没有重启、respring、kill SpringBoard
  或 RunningBoard。`uptime` 仍 15 天，SpringBoard 仍 PID 84802。

### 4.2 剩余失败（尚未解决）

修复 csparser 后，尝试缩小 152 的排查范围（都与已信任 csparser 的状态下）：

- `security add-generic-password -a … -s … -w … /Users/root/.../login.keychain-db` 显式
  路径 → rc152；再带 `-A` → rc152。
- `security show-keychain-info <login>` → `SecKeychainCopySettings ...: One or more
  parameters passed to a function were not valid.` rc206。
- `HOME=/Users/root security show-keychain-info` 也一样 rc206；`security unlock-keychain -p ""`
  → rc206；`security list-keychains` → `SecKeychainCopySearchList: ... not valid` rc1。
- 试图新建临时 keychain（`/private/tmp/round52_test.keychain-db`、用户 Keychains 下的
  `round52_test.keychain-db`、`round52_test.keychain`）→ `SecKeychainCreate ...: One or
  more parameters passed to a function were not valid.` rc206；文件没有创建。测试后
  Keychains 目录仍只有原 `login.keychain-db`（20460 B，Dec20）和 `.fl34AC2A0A`，无残留。
- `login.keychain-db` 头是 Apple 的 `kych`（非 SQLite 文件）；拿 SQLite 读它报
  “file is not a database”是格式预期，**不能据此说 keychain 损坏**。没有修改/覆盖该文件。
- 下一步应查 Security.framework 的授权/ACL/XPC 分支为什么给 errSecParam/“Unable to obtain
  authorization”，而不是继续查已经修好的 csparser/requirement 初始化。

## 5. 回滚 / 重启后的重现 / 证据

- 本轮持久文件变更：**无**（没改 securityd/csparser/keychain，也没写 LaunchDaemon）。
  只执行了两个 `jbctl trustcache add`；重启后 trustcache 清空，在下次使用 Keychain 前
  重新加即可：
  ```bash
  for h in 6d6f72d8ec47453066d8a577f841cc0a912130b9 982017ebe53dc643b351caac95a2bca94ce6ee2d; do
    sudo /var/jb/usr/bin/jbctl trustcache add "$h"
  done
  ```
  重启后若 securityd 又因老路径崩溃（因为 trustcache 丢失），同样是先加这两个 hash；
  不需要重签、不需要改 csparser 文件。
- 运行态唯一副作用：securityd 从 84894 换成 6640（经正常 `launchctl start`），当前健康。
- 证据在 `padmac-tcc-fix/evidence/round52_*`：
  `securityd_fixup_probe.txt`、`securityd_abort_fn_head.txt`、`securityd_abort_fn_tail.txt`、
  `sec_headers.txt`、`check_csparser.txt`、`csparser_bundle.txt`、`csparser_load.txt`、
  `sec_req_test.txt`、`sec_req_test2.txt`、`sec_req_test_c.txt`、`sec_req_arm64e.txt`、
  `csparser_trust.txt`、`keychain_write_test.txt`、`keychain_write_test_after_restart.txt`、
  `keychain_path_test.txt`、`keychain_path_test_after_restart.txt`、`keychain_state.txt`、
  `keychain_home_test.txt`、`new_keychain_test.txt`、`new_keychain_test2.txt`、
  `new_keychain_test3.txt`、`restart_securityd.txt`、`after_kill_probe.txt`、
  `start_securityd.txt`、`securityd_state.txt`、`final_state.txt`、`kc_header.txt`。
- 脚本：`scripts/keychain/round52_*.sh` / `.py` / `.c`
  （关键：`round52_csparser_trust.sh` 是 trustcache 修复步骤；
  `round52_sec_req_test.c` + `round52_sec_req_arm64e.sh` 是 -50→0 的独立验证）。
