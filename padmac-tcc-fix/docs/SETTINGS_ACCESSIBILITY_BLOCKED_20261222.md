# 设置里点 + 无法添加 Accessibility — 续查与当前阻塞（2026-12-22）

> **已解决（后续）**：见 `TCC_ACCESSIBILITY_FIX_20261222.md`。
> 最终通过启动/注入 tccd.system 的 responsibility shim + 写 TCC allow 行，使 accessibility/screenRecording 均为 true，
> 并实测 getState（80 elements / 6322 chars）和 screenshot（127,919 bytes）成功；不需要再用 `+`。
> 下列内容是解决前的排查记录。

接上一份 `SETTINGS_WHITE_SCREEN_FIXED_20261222.md`：白屏已修好后，用户打开 Accessibility 页面，列表 No Items；
点左下角 `+` 完全没反应；往 macOS TCC.db 插入记录后重进仍 No Items。

## 实测

### 1. `+` 按钮（UI）

- 截图可见 Privacy & Security → Accessibility 子页：文案 “Allow the applications below to control your computer.”，
  No Items，`+` 黑色可用，`−` 灰色禁用。
- 用户点击 `+` 的时刻（22:27:40.239）System Settings[36695] 只有3条无文本 activity；此后无新窗口/对话框（截图 hash 完全一样）。
- 没有新的 `openAndSavePanelService` 消费进程/请求（哪些 service stub 日志都是我们终端下 clang/env/log 等自身产生的）。
- `sample 36737`：AccessibilitySettingsExtension 主线程正常 `NSXPCListener resume → macws_xpc_main → xpc_main` 等待，未见 NSOpenPanel/FilePanel stack。
- 结论：`+` 的 action 没走到文件选择器。仓库里的 `LocalFilePanel.m`（NSUseRemoteSavePanel=NO 的进程内面板修复）
  已在部署的 libmachook 里、扩展内副本同 SHA（114537…），但无法用 launchctl setenv 给被 RunningBoard 拉起的扩展传
  `MACWS_FILE_PANEL_DIAG` 环境，未能直接验证 constructor 是否生效。**这是 `+` 无反应这一层的原因之一，但还没找到确定细节。**

### 2. 更底层：macOS 的 `com.apple.tccd.system` 原本根本没有运行

- `launchctl print system/com.apple.tccd.system` → `Could not find service ...`
- 仅有宿主 iOS 的 user tccd（`user/501/com.apple.tccd`, PID11490，DB=/private/var/mobile/Library/TCC/TCC.db）。
- AX 查询报：`launchd ... failed lookup: name = com.apple.tccd.system, requestor = dsh-cua-native, error = 3: No such process`
- rootfs 自带 `/System/Library/LaunchDaemons/com.apple.tccd.system.plist`（tccd system）；
  参照 padmac 的 `/var/jb/usr/macOS/LaunchDaemons` 写法，我写了包装 plist：
  ```
  Label = com.apple.tccd.system
  ProgramArguments = [/var/jb/usr/macOS/bin/launchdchrootexec, 0, 0, /var/mnt/rootfs,
                      /System/Library/PrivateFrameworks/TCC.framework/Support/tccd, system]
  MachServices = { com.apple.tccd.system = true }; RunAtLoad = true
  → /var/jb/usr/macOS/LaunchDaemons/com.apple.tccd.system.plist
  ```
  `launchctl load` 成功。得到 root 的 tccd system（当时 PID47001；日志写 `/private/var/mobile/tccd-system.log` 与 .err.log）。
- 它创建了 **macOS TCC.db**：`/var/mnt/rootfs/Library/Application Support/com.apple.TCC/TCC.db`（57,344B，version 27），
  此前这台 padmac rootfs 里并不存在这个 DB。
- `com.apple.tccd.system` 起后，AX 查询的 "No such process" 消失了，但每次 `TCCAccessRequest` 仍有：
  ```
  ERROR: responsibility_get_responsible_audit_token_for_audit_token() from PID[47020]: (#103) Policy not found
  ERROR: Failed to create attribution chain from message.
  ```
  → TCC 无法把请求归属到 responsible process，直接返回失败（AXIsProcessTrusted 仍 false，prohibit prompt 也不弹）。

### 3. 直接写新 macOS TCC.db 的记录也没用

- 备份 DB 为 `TCC.db.cua13-bak`。
- 插入：
  ```
  kTCCServiceAccessibility | com.deepseek.harness.computer-use | client_type=0 | auth_value=2 | auth_reason=3 | auth_version=1 | csreq=NULL | UNUSED
  ```
- kickstart 重启 system tccd 后，`getCapabilities` 仍 `accessibility=false, screenRecording=false`。
- tccd.system 日志对 helper 的 TCCAccessRequest 仍 #103 Policy not found。
- 用户重进 Accessibility 列表仍是 No Items（也说明列表可能读的仍是别处/或只显示带有效 csreq 的条目）。
- 另：用 DYLD_INSERT_LIBRARIES 在 CUA helper 里调用 `AXIsProcessTrustedWithOptions(prompt:true)`（dylib 成功运行，
  日志 trusted=0）：tccd.system 起来之前查询不到服务；起来之后仍被 attribution 挡死，没有系统授权提示。

## 当前结论

现在不是 “+ 按钮 / 点错 / TCC 数据行” 这么单一：即使有 tccd.system 和一条 allow 记录，
**padmac 的 macOS TCC 仍无法为 dsh-cua-native 建立 responsible-process 归属链**，所以：
- `AXIsProcessTrusted()` 永远 false；
- prompt 不弹；
- 手动勾选/加记录也未必能对 `AXIsProcessTrusted` 生效；
- `+` 按钮本身也没有走到文件选择器（file panel 层有待单独查）。

## 本轮改动（当前留存在设备）

- 新增 `/var/jb/usr/macOS/LaunchDaemons/com.apple.tccd.system.plist` 并 `launchctl load`（root tccd.system 目前仍运行）。
- 生成 `/var/mnt/rootfs/Library/Application Support/com.apple.TCC/TCC.db`（tccd.system 新建），含一条 AX allow 行；旧空库备份 `TCC.db.cua13-bak`。
- 创建 `/private/tmp/cua13/macws_ax_prompt.dylib`、`start_cua13_server_prompt.py` 用于 AX prompt 试验；测试 helper 服务可能仍在 runding（socket `/private/tmp/dsh-cua-0/44e18...sock`）。
- 没有改动 system/DSH 安装；没有改 rootfs 安装文件（tccd.system plist 是新增，第三方启动）。

## 下一步可能的修法

1. **让 TCC 得到 responsible process**（最关键）：
   - 用 responsibility 私有 API（`responsibility_spawnattrs_setdisclaim` / 相关）为 helper 的 audit token 建立归属；
   - 或让 helper 由真正的 macOS LaunchServices app 上下文启动（NSWorkspace 在 padmac 失败；也许通过长期运行 macOS `lsd`/launchd 作业）；
   - 或修补 tccd 的 responsibility 查询，让它能识别这个 chroot 程序的 responsible token。
   - 需要先定位 `responsibility_get_responsible_audit_token_for_audit_token` 为何返回 #103（负责服务的政策/DB 不在或无法查）。
2. 找 **用户域 macOS tccd**（`com.apple.tccd` 名字被 iOS 的占用）或看是否 Accessibility 归类在 user DB；若需 user tccd，要用不同 Mach 名 + libmachook service 映射。
3. 继续查 `+` 按钮：确认 LocalFilePanel 构造器是否真正执行、是否设置到了 `NSUserDefaults`；可给 SettingsExtension 传 diag env（目前 launchctl setenv 没传到 RunningBoard 扩展）。
4. 如果 TCC 归属仍不能修：DSH CUA 的官方 AX 权限路线可能走不通，只能回到 MacPad 自己的输入桥做非 AX 的替代。
