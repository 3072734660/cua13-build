# diskutil round 68：bootstrap_look_up 成功拿到 com.apple.diskmanagementd；Server not available 在 lookup 之后（2026-12-25）

**本轮确认一个关键排除项。** round67 的 C `bootstrap_look_up` 测试因为 `cc` JIT 断言未编译成功；
本轮用 **Python ctypes** 直接调 Mach API（不编译）完成测试：在工作 context 里
`bootstrap_look_up` 能成功拿到 `com.apple.diskmanagementd` 的 port。因此
`diskutil` 的 `[framework] Server not available` **不是** because service 未注册或
bootstrap 名称不存在（至少同一个 root/run_bash bootstrap 中 lookup 是成功的）。

## 1. ctypes 尝试

1. `round68_bootstrap_lookup.py`：从 libSystem.B.dylib 成功读 `mach_task_self_=515`，
   但 `task_get_bootstrap_port` 符号不存在（AttributeError dlsym not found）。
2. `round68b_bootstrap_lookup.py`：改用
   `libsystem_kernel.task_get_special_port(task_self, 4 /*TASK_BOOTSTRAP_PORT*/, &bp)`，
   得到 kr=0、**bp=2055**；从 `/usr/lib/system/liblaunch.dylib` 找到 `bootstrap_look_up`。
3. 在临时 load diskmanagementd 后（`round68b_bootstrap_test.txt`）结果：

```
mach_task_self_ 515
task_get_special_port(bootstrap=4) kr= 0 bp= 2055
bootstrap_look_up in /usr/lib/system/liblaunch.dylib
com.apple.system.opendirectoryd.libinfo lookup kr= 0 port= 2563
com.apple.diskmanagementd lookup kr= 0 port= 5635
com.apple.audio.AudioComponentRegistrar lookup kr= 1102 port= 0
com.apple.metadata.mds.xpcs lookup kr= 0 port= 5379
```

- 正对照（opendirectoryd libinfo）：kr0，成功；
- **目标 `com.apple.diskmanagementd`：kr0，port5635，成功**；
- 负对照 AudioComponentRegistrar：kr1102（bootstrap unknown service），port0。
- mds.xpcs 也 kr0。

## 2. 推断

- `com.apple.diskmanagementd` 服务当前确实注册在 launchd bootstrap 中且名字可 lookup；
  round64 的 `[framework] Server not available` 不是 “服务不存在/未注册” 的 bootstrap
  lookup 失败，而是 **lookup 之后**：XPC 连接建立/握手、协议版本、DiskArbitration会话、
  身份/entitlement、或 client 内部的另一个 server 请求失败。
- 之前考虑的“launchd domain mismatch / MachServices 名字不对/未 checkin”可基本排除
  （至少在跑 diskutil 的同一 root context 下 lookup 成功）。
- 为什么 opendirectoryd 正常但 diskmanagementd 的 client 失败仍需继续查：
  可能 DiskManagement framework (dyld cache) 还调用别的 XPC 服务；或者 daemon 已注册
  但不响应它的 XPC request（daemon 没有 stderr 错误）。
  建议下一步对该 XPC 调用做 xpc trace / dtrace 或抓 `launchctl print` 的 transaction，
  或用 lldb 看 diskutil 的 `[framework] Server not available` 返回点。

## 3. 状态与清理

- 测试时 load diskmanagementd → PID 24395，之后 unload 成功；4 个基础 daemon 仍在：
  opendirectoryd 23418、diskarbitration 23655、mds 23723、mds_stores 23743。
- 无新 trustcache、无系统文件修改。c 编译器 JIT 问题未再使用（改用 Python ctypes）。
- 证据：`padmac-tcc-fix/evidence/round68*.txt`；脚本 `scripts/diskutil/round68*.py/sh`。
