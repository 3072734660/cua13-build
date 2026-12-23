# System Events process 集合 -600：二进制 imports 与 launchd 域检查（round 33）

`get name` / `get version` 成功、所有 `process` 集合查询 -600（round 32）。本轮查看
System Events 主二进制（496672 bytes，fat；arm64e slice）与 launchd 域。

## imports（dyld_info -arch arm64e -imports）

进程相关符号显示它使用旧的 Process Manager/PSN 路径，而不是直接 proc_* 列表：

```
_CopyProcessName  _GetProcessForPID  _IsProcessVisible  _SameProcess
_SetFrontProcess  _ShowHideProcess   __GetFrontUIProcess
__LSCopyApplicationArray  __LSCopyApplicationInformation
__LSNextApplication  __LSOpenCFURLRef ... _NSWorkspace _NSRunningApplication
_AXIsProcessTrusted
```

它还有 `applicationProcesses` / `processes` class strings 等。因此 -600 发生在
Process Manager / LaunchServices application array / accessibility 这一层（具体哪一步尚无证据）。

## launchd / Aqua 会话

常见 macOS 后台/SSH 下 System Events process 查询 -600 与不在 Aqua session 有关。尝试：

- `launchctl print gui/0`、`launchctl print gui/501`、`launchctl procinfo 60321 (Finder)`
  在本环境都**无输出**（host iOS launchd 可能不支持该子命令/域）。
- `launchctl asuser 0 /usr/bin/osascript ... count processes` 和 `asuser 501` 都返回
  `Failed to get user context: 1: Operation not permitted`，无法验证。
- 普通 osascript 仍 -600。

因此“需要 Aqua session”仍是 **THEORY**：程序 imports 与现象符合，但本环境无法用
launchctl asuser 验证。没有其他有证据的根因。

## 清理

测试用的手动 System Events PID 75507 已 kill；无残留。osascript 回到原来的 -10810。
本轮无持久配置改动。

证据：`evidence/round47_*`；脚本 `scripts/libmachook/round47_*`。
