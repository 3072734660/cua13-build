# System Events process 查询 round 72 重测：仍 -600（2026-12-25）

在 dscl/OpenDirectory、DiskArb、mds 已恢复后的新环境重测 round32/33 的 -600。

## 方法

`round72_systemevents_retry.sh`：在 chroot 内手工启动
`/System/Library/CoreServices/System Events.app/Contents/MacOS/System Events`（进程 27943），
2 秒后确认 SE_ALIVE=yes，然后使用 `/usr/bin/osascript -e` 依次查询，最后 kill 进程。

## 结果（原样）

| AppleScript | 结果 |
| --- | --- |
| `tell application "System Events" to get name` | `System Events`，rc0 |
| `... get version` | `1.3.6`，rc0 |
| `... count processes` | execution error -600 应用程序没有运行，rc1 |
| `... exists process "Finder"` | -600，rc1 |
| `... get name of every process` | -600，rc1 |

- System Events 进程存活且 AppleScript 通道可拿 name/version；一访问 process/application
  process 集合就在 System Events 内部 -600。
- round32/33 后新增的 dscl/mds/DiskArb 恢复**没有**修复此问题；仍属未解项。
- 清理：kill 27943（Terminated:15），`ps` 无 System Events 残留；无持久改动。
- 当前 4 个 daemon 未动。证据：`padmac-tcc-fix/evidence/round72_systemevents_retry.txt`；
  脚本 `scripts/spotlight/round72_systemevents_retry.sh`。
- 下一步（与旧结论一致）：在 System Events 处理 process 请求路径查
  NSWorkspace/Process Manager/LaunchServices 的哪一步返回 procNotFound；暂不影响 osascript
  基本用法（name/version 可）。
