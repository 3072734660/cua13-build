# 3d 项目说明里的两项遗留：AppleScript 与模拟键盘（2026-12-23 00:xx）

3d 会话（`3d_chat_session.v4.jsonl`）在 macOS 13.4 backport 完成前说过：
“系统的 AppleScript 组件不可用，模拟键盘输入也没有获得辅助功能授权”。
在 `TCC_ACCESSIBILITY_FIX_20261222.md` 之后复测这两项，结果如下（设备 iPad13,5，Ventura 13.4 22F66）。

## 1. AppleScript

复测原命令：

```
osascript -e 'return 1+1'
→ osascript: can't open default scripting component.   (rc=1)
```

原因不是 TCC，而是 AMFI 签名准入。统一日志（osascript PID 73110、73129）：

```
AMFI: '/System/Library/Components/AppleScript.component/Contents/MacOS/AppleScript':
      unsuitable CT policy 0x8 for this platform/device, rejecting signature.
```

`AppleScript.component` 是 universal，两个 slice CDHash：
`ed7ee0e05a5b5dc24aa11824d96d56231d99e62e`、`9abaaa380a7933ef4a40d5cfa7b1d0372effe0a2`。
检查 `jbctl trustcache info` 两者都不在。

修复：不修改组件文件，只把两个 CDHash 加入 trustcache：

```
for H in $(ldid -h AppleScript | awk -F= '/^CDHash=/{print $2}'); do
  jbctl trustcache add "$H"
done
```

结果：

- `osascript -e 'return 1+1'` → `2`，rc=0。
- `osascript -e 'tell application "Finder" to get name'` → `Finder`，rc=0。
- 不再出现 “can't open default scripting component”。

边界（尚未修）：

- `tell application "System Events" ...` 报 `-10810`，日志可见
  `LS launch com.apple.systemevents target:(null)` —— 是 LaunchServices 对该应用的定位/启动失败，不是 AppleScript 组件加载。
- `tell application "System Settings" to activate` 报 `-600 应用程序没有运行`；对 Finder 的 AppleScript 查询也会间歇出现 -600。
  与 padmac 的 LaunchServices 映射不完整有关（同 `open x-apple.systempreferences:`、NSWorkspace open 的 -600 一致）。

## 2. 模拟键盘输入

先看权限：`getCapabilities` 已是 accessibility=true / screenRecording=true（上轮 TCC 修复）。
在前台 Finder 3d 窗口测试 CUA 的真实键盘路径（同一 helper 连接，windowId 2803）：

| 调用 | 结果 | getState 观察 |
|---|---|---|
| `pressKey f + command`（默认 app-directed） | dispatched true | 搜索框出现（elements 71→83），AXTextField element 62 value="" |
| `pressKey a` | dispatched true | 该 AXTextField value="a" |
| `typeText "bc"` | dispatched true | 该 AXTextField value="abc" |
| `pressKey escape` | dispatched true | — |

因此 **DSH CUA 的 pressKey / typeText（默认 app-directed）已经实测可用**，原来“模拟键盘没有辅助功能授权”的阻塞已解除。

但 `useSystemInput:true`（全局 HID tap / CGEventPost）仍未产生输入：

- 在 Finder 搜索框（已有 value "abc"）上调用 `pressKey a/useSystemInput:true`，以及干净的
  `pressKey f + command + useSystemInput:true`：都返回 `{"dispatched":true}`，但字段不变。
- tccd 日志确实显示系统请求了 `kTCCServicePostEvent` 并 **authValue=2, authReason=3** 放行
  （helper PID74748，msgID .5，00:05:47.632）。
- 这是 padmac 的已知边界：`AppInputBridge.m:3-7` 注释说 macwsinputd 跨 chroot 的
  `CGEventPost` 不可用（当时 CGPreflightPostEventAccess=NO，CGWindowListCopyWindowInfo 为 NULL），
  所以 padmac 自己改走 AppInputBridge / 按 PID 的 AppKit 事件。
- 目前 CUA 的 app-directed pressKey/typeText 就是可用的键盘方案；`useSystemInput:true` 暂不建议使用。

## 证据文件

- `round25_osascript_retest.txt`
- `round25_osascript_logs.txt`（AppleScript.component AMFI 0x8 拒绝）
- `round25_applescript_component_inspect.txt`
- `round25_applescript_trustcache_test.txt`（加入 trustcache 后 1+1 → 2）
- `round25_osascript_apps_test.txt`（Finder 成功、System Events -10810）
- `round25_run_keyboard_finder.txt`（pressKey a / typeText bc → abc）
- `round25_system_key_tcc_logs.txt`（PostEvent authValue=2）
- `round25_run_systeminput_only2.txt`（useSystemInput 仍不产生输入）
- `round25_probe_state_finder_settings.txt`（Finder getState OK 71 elements；Settings 在后台时 -25204）

## 备注

- AppleScript 修复只加了两个 trustcache CDHash，没有改 rootfs 里的组件文件。
- 未做整机重启验证。若重启后 trustcache 列表丢失，重新对两个 CDHash `jbctl trustcache add` 即可。
