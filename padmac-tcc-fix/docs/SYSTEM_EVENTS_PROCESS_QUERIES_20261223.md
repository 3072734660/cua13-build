# System Events 已能连上：/ name /version 成功，process 集合查询仍 -600（round 32）

上一轮直接启动 System Events 后 `get name of first process` 报 -600；本轮做最小查询，
**纠正“AppleScript 连接失败”的解读**：

| 命令 | 结果 |
| --- | --- |
| `tell application "System Events" to get name` | `System Events`，rc0 |
| `... get version` | `1.3.6`，rc0 |
| `... count processes` | -600 应用程序没有运行，rc1 |
| `... exists process "Finder"` | -600 |
| `... get name of process "Finder"` | -600 |
| `... get name of every application process` | -600 |
| `... get name of first application process whose frontmost is true` | -600 |
| JXA `Application("System Events").name()` | `can't open JavaScript scripting component`（未修） |

所以 AppleScript→System Events 的通道是通的，能拿到应用的 name/version；一旦访问
**process / application process 集合**就在 System Events 内部返回 procNotFound (-600)，
即使 Finder/WindowServer 等在运行。

## 换 hostd 启动路径结果相同

确认 `/usr/local/bin/open` 是 wrapper：只有 `open -a/-b` 才走 hostd 启动；`open <path>`
会转给 stock /usr/bin/open（所以之前是 RBS -10810）。本轮先 kill 手工进程，再执行：

```
open -a "/System/Library/CoreServices/System Events.app"
```

hostd 确实启动了 System Events PID 75072，但 wrapper 等待窗口超时后报
`hostd launch failed: … custom-path 已启动，但 30 秒内没有发布可捕获的 AppKit 窗口`
（System Events 是 UIElement，本就没有普通窗口）。PID 75072 存活，说明启动方式、上下文
不是 -600 的根因：不管手工启动还是 hostd 启动，`count processes` 都 -600。

清理：kill 75072 后无残留进程，osascript 回到 -10810。本轮无持久配置改动。

下一步：在 System Events 处理 "process" 请求的内部路径（NSWorkspace/Process Manager/
LaunchServices 进程表）找哪一步返回 procNotFound；或查它的 scripting addition 是否缺依赖。
证据：`evidence/round46_*`；脚本：`scripts/libmachook/round46_*`。
