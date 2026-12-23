# Keychain 写入复测：仍会阻塞并打崩 securityd（2026-12-23，round 24）

## 基线（本轮开始）

- `security default-keychain` → `"/Users/root/Library/Keychains/login.keychain-db"`，rc 0；
  `security list-keychains` 也正常列出 3 个 keychain。
- 宿主 launchctl：`com.macwsguide.securityd` = `37110 -6`，但 PID 37110 实际还活着
  （etime 4h41m）；-6 是上次退出状态，不是“当前一定不在”。
- `securityd-2026-12-23-191533.ips` 和更早的崩溃仍是最新记录。

## 两个写测试与一个测量陷阱

### 测试 1（`cua13.r24.test`）— rc 被管道掩盖

脚本用 `timeout 20 ... 'security add-generic-password ...' | tail -8`，随后用
`echo "$?"` 打印 rc。**这个 rc 是 `tail` 的 rc，不是 security 的 rc**（因此日志里的 add rc=0
不可信）。之后执行 `find-generic-password` 报
`The specified item could not be found in the keychain.`。
所以测试 1 没有证明写入成功，也没有留下可确认的测试项。

### 测试 2（`cua13.r24.test2`）— 无限阻塞

改用 chroot 内 `; echo ADD_RC=$?` 的正确做法。`security add-generic-password -s cua13.r24.test2
-a cua13-r24 -w r24-temp-password2` 启动后超过 3 分钟仍在运行：

```
62104 1 S 03:18 security add-generic-password -s cua13.r24.test2 -a cua13-r24 -w r24-temp-password2
```

`timeout 25` 包裹的是宿主 `sudo ... run_bash.sh`，并没有让 chroot 内的 security 子进程退出
（它变为 PPID 1 的 orphan）。所以这种 `timeout` 写法并不能保护 Keychain 写测试。
最终用 `sudo -n kill -9 62104` 清理，之后 `ps` 不再有该测试 security 客户端。

## securityd 崩溃

测试期间的 2 份新报告（均为 `EXC_CRASH`、`SIGABRT`，主线程）：

- `securityd-2026-12-24-000715.ips`，PID 37110，00:07:12
- `securityd-2026-12-24-000749.ips`，PID 62020，00:07:47

两条的 faulting stack 相同：

```
__pthread_kill
pthread_kill
__abort
securityd +0x45008
_dispatch_client_callout
_dispatch_once_callout
securityd +0x44bf4
securityd +0x3ee90
securityd +0xf7f4
…
securityd main → dyld start
```

报告的 `exception` 只有 `EXC_CRASH` / `SIGABRT`，没有 assertion 文本可直接读取。
这说明写入路径的一个 `dispatch_once` 初始化会 abort，securityd restart 后仍可能在下次写时再
发生。测试后宿主 launchctl 为 `62213 -6 com.macwsguide.securityd`，62213 仍活着；
与测试前（`37110 -6` 且活）状态形态相同。清理后无残留 security 客户端；boottime 未变。

## 结论

**Keychain 写入仍未修好**：读取 default/list 正常，但 add 会阻塞，且 securityd 随测试 abort。
本轮没有改任何持久配置；没有可确认写入的测试项。

下一步：需要定位 `securityd +0x44bf4` 的 `dispatch_once` 初始化所对应的依赖（可从 disasm/符号
或 crash 前后 message 找），或找一种可用 lldb 对该初始化做更细的栈。不要在没有超时和
孤儿进程清理的情况下重复 `security add-generic-password`。

证据：`evidence/round38_*`；脚本：`scripts/keychain/round38_*.sh`。
