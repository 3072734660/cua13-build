# System Events：lsregister、直接启动与 -600 调查（2026-12-23，round 31）

`osascript -e 'tell application "System Events" ...'` 仍 `-10810`。本轮确认 app 本身存在，
尝试绕开 LaunchServices/RBS 直接启动它，结果 AppleScript 变成 `-600`。

## 事实

- `/System/Library/CoreServices/System Events.app` 存在完好，Info.plist 的
  CFBundleIdentifier 是 `com.apple.systemevents`（CFBundleExecutable "System Events"）。
- `lsregister -f "/System/Library/CoreServices/System Events.app"` rc0；
  `lsregister -dump` 显示 com.apple.systemevents 已注册。**之后 osascript 仍 -10810**。
- `open "/System/Library/CoreServices/System Events.app"` 失败，返回
  `RBSRequestErrorDomain Code=5` / `RBSAssertionErrorDomain Code=2`：
  “无法执行 launch request”、“Could not find attribute name in domain plist”。
  这是 host runningboardd 的 macOS attribute 缺失问题（与旧证据一致），不是 app 文件缺失。

## 绕开 LS 直接启动

在 chroot 中把 app 的二进制后台启动（不 nohup；`nohup` 在无 tty 环境报
`can't detach from console`），成功得到 PID 74010：

```
/System/Library/CoreServices/System Events.app/Contents/MacOS/System Events
```

- stderr 为空，进程存活；`lsappinfo list` 显示它是 UIElement、ASN 0x0-0x83083、pid 74010。
- 但 osascript 改报 `-600 应用程序没有运行`，英文名、`application id
  "com.apple.systemevents"`、中文名“系统事件”都一样。
- sample 74010 显示主线程正常在 `NSApplicationMain → -[NSApplication run] →
  CFRunLoopRunSpecific → mach_msg`；不是启动卡死。NSEventThread 和 AppInput 线程也在。
- kill 74010 后 osascript 回到 -10810。因此该 -600 只在“已手工启动的进程存在”时出现。

## 结论 / 下一步

System Events 仍不可用：经 LaunchServices 被 RBS domain-plist attribute 拒绝；绕开 LS 手工
启动进程能被 lsappinfo 识别、事件循环健康，但 AppleEvent 仍报“未运行”（-600）。
需要继续查 AppleScript 的 target/running 判定或对 RunningBoard domain plist 的修复；
本轮没有改任何持久配置（lsregister 只是重新注册了已有 app）。

证据：`evidence/round45_*`（含 sample、lsappinfo、open 错误）；脚本
`scripts/libmachook/round45_*`。
