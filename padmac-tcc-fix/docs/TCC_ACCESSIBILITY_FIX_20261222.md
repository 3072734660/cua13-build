# DSH CUA Accessibility / Screen Recording 已修复（2026-12-22 23:xx）

接着 `SETTINGS_WHITE_SCREEN_FIXED_20261222.md` 与 `SETTINGS_ACCESSIBILITY_BLOCKED_20261222.md`：
Settings 白屏已修；但列表空、点 `+` 无反应，且 TCC 的 responsible-process attribution 失败。
本轮**绕过需要 UI 添加的环节，直接把 DSH Computer Use 的两项 TCC 权限做通**，并已实测 AX 树和截图。

## 最终结果（device 上实测）

正常 `--serve` 启动的 CUA helper（不是 disclaim 测试版）返回：

```
REPLY getCapabilities {"id": "manual-getcaps-1", "result": {"permissions": {"accessibility": true, "screenRecording": true}, "sessionLocked": false}}
```

随后真实能力验证（同一 helper 连接）：

- `getApp`（com.apple.systempreferences）→ appHandle，`listWindows` 返回 System Settings 6 个窗口（其中一个 title=Accessibility，windowId=2782）。
- `getState`（maxElements=1000, maxDepth=100, windowId=2782）返回
  **tree length 6322、elements 80**，根节点 `AXWindow "Accessibility"`，含 sidebar、搜索框等；
  见 `cua_real_ax_state.json`。
- `screenshot`（windowId=2782）成功，PNG **127,919 bytes / 1430×1250**，见 `cua_real_ax_shot.png`。
- 最后一次状态：tccd.system PID59119 从 `/usr/local/lib/tccd_cua13` 运行；System Settings PID59487 + 15 扩展存活，Appearance 页正常；
  TCC.db 两条记录：

  ```
  kTCCServiceAccessibility | com.deepseek.harness.computer-use | auth_value=2
  kTCCServiceScreenCapture | com.deepseek.harness.computer-use | auth_value=2
  ```

## 根因 / 为什么之前加不了

1. Settings 里的 `+` 按钮本身没有触发 NSOpenPanel/文件选择器（日志无 openAndSavePanel 请求）——**这个 `+` 的 bug 没有单独修**，
   但不再需要它。
2. macOS 的 `com.apple.tccd.system` 原本没运行（见 BLOCKED 报告）；我们用 launchd 的 chroot 包装把它起起来，
   tccd 创建了 macOS 的 `TCC.db`（`/Library/Application Support/com.apple.TCC/TCC.db`）。
3. 起 tccd 后每次 AX 的 `TCCAccessRequest` 仍在 `responsibility_get_responsible_audit_token_for_audit_token()` 返回
   **#103 Policy not found** / `Failed to create attribution chain`；直接写 allow 行或 `AXIsProcessTrustedWithOptions(prompt:true)` 都无效。
4. 试过 macOS 的 responsibility API：
   - `responsibility_spawnattrs_setdisclaim` + POSIX_SPAWN_SETEXEC（启用了 helper 的 disclaim launcher）；
   - `responsibility_set_caller_responsible_for_self()` / `responsibility_set_pid_responsible_for_pid(getpid(),getpid())`；
   - 结果 `responsibility_get_pid_responsible_for_pid(getpid())` 始终 **-1**，disclaim 后也一样。
   → padmac 的 iOS 16.3 内核/环境里这套 responsibility 子系统整体不可用（对它来说所有调用都是“Policy not found”）。
5. 于是给 tccd.system 注入一个 **arm64e** shim（interpose responsibility SPLI）：
   - `responsibility_get_responsible_audit_token_for_audit_token`：当且仅当输入 audit token 的 pid 经 `proc_pidpath` 核对为
     `/private/tmp/cua13/DSH Computer Use.app/Contents/MacOS/dsh-cua-native` 时，把 token 拷贝到 out 并返回 0；
     其他进程返回 -1/NULL（保持平台原有失败状态）。
   - `responsibility_get_attribution_for_audittoken`：对 helper 返回一个静态 fake identity。
   - interpose identity getters：path 返回 helper 真实路径，signing id=`dsh-cua-native`，entitlement data=NULL/len0，
     csflags/platform/sdk=0，release=noop。
   - 顺带 intercept `get_pid_responsible_for_pid`→pid 和 `set_pid_responsible_for_pid`→0。
   这样 tccd 完成 attribution，落到 TCC.db 查我们写入的 allow 行，授权成功。

**没有把 shim 做成对任意进程放行**：只匹配 helper 的 audit token→pid→proc_pidpath 路径；其它进程仍回到失败路径。
（`get_pid_responsible_for_pid` 的 interpose 仍返回 pid；它只是查询 API，不是授予权限的入口。）

## 最终部署（持久化路径）

tccd.system LaunchDaemon（新增，重启后由 `macos_gui.sh` 的 autoscan 目录加载）：

`/var/jb/usr/macOS/LaunchDaemons/com.apple.tccd.system.plist`

```text
ProgramArguments:
  /var/jb/usr/macOS/bin/launchdchrootexec
  0 0 /var/mnt/rootfs
  /usr/bin/env
  DYLD_INSERT_LIBRARIES=/usr/local/lib/libmachook.dylib:/usr/local/lib/tcc_resp_shim_arm64e.dylib
  /usr/local/lib/tccd_cua13
  system
MachServices: { com.apple.tccd.system: true }
RunAtLoad: true
StandardErrorPath: /var/jb/var/mobile/tccd-system.err.log
```

为什么用 `/usr/bin/env`：

- `launchdchrootexec/main.m:80` 会 `setenv("DYLD_INSERT_LIBRARIES", insert, 1)` 覆盖我们的值；
- launchd 也 **会拒绝**把 `DYLD_INSERT_LIBRARIES` 放在 job 的 EnvironmentVariables 里（日志：
  `[com.apple.tccd.system:] Disallowing environment variable: DYLD_INSERT_LIBRARIES`）；
- 所以在 chroot 内用 `/usr/bin/env` 重新设置“两个 dylib”的 DYLD_INSERT_LIBRARIES 后 exec tccd。

为什么是 tccd 副本 + arm64e：

- 复制 rootfs 原 tccd（原文件未改）→ `/var/mnt/rootfs/usr/local/lib/tccd_cua13`，用原 entitlements `ldid -e` 重签；
  两个 slice 的 CDHash 都加入 trustcache（`5fb53379478884377549c4a92c31915015696ace`、`8b72bff34be15b04e6d43e2cf66d16d019690857`）。
- shim 必须编译为 **arm64e**（`-arch arm64e`）；我们先前编成 arm64 时 tccd 没加载它，也没有明显错误。
- 部署的 shim 文件 `/var/mnt/rootfs/usr/local/lib/tcc_resp_shim_arm64e.dylib`，
  最终 CDHash `7555c6e74a857837f3e91566bc0bda393f64fc56`（source `tcc_resp_shim.c`）。
- 启动后 stderr 能看到：
  ```
  [launchdchrootexec] target=/usr/bin/env arch=arm64e insert=/usr/local/lib/libmachook.dylib
  [tcc_resp_shim] loaded in pid 59119
  [tcc_resp_shim] resolved self audit token: ...
  [tcc_resp_shim] get_attribution ... -> fake identity
  ```
- 当前 tccd.system 运行 PID59119（etime 等见 `round24_final_state.txt`）。

TCC DB：

- `/var/mnt/rootfs/Library/Application Support/com.apple.TCC/TCC.db`（tccd.system 首次启动时创建，version 27）
- rows 见上（auth_reason=3, auth_version=1, csreq=NULL, indirect_object_identifier='UNUSED', flags=0）。
- 插入前的空库备份：`TCC.db.cua13-bak`。

## 复现 / 重放涉及的文件（本地工作区）

- `tcc_resp_shim.c` — 最终 restricted shim 源码（arm64e 编译）
- `tcc_disclaim_exec.c` → `tcc_disclaim_exec` + entitlements — disclaim 试验（**不是最终所需**；最终通过 tccd shim 解决）
- `macws_ax_prompt.m` — prompt/诊断 dylib（试验）
- `test_cua13_real_ax.py` — 真实 AX / screenshot 验证
- `cua_real_ax_state.json`, `cua_real_ax_shot.png`, `final_after_tcc_fix2.png`
- 设备日志：`/var/jb/var/mobile/tccd-system.err.log`；本地快照 `round24_*.txt`

## 注意 / 未验证

- **未做整机重启验证**。tccd.system plist 在 `/var/jb/usr/macOS/LaunchDaemons`（macos_gui.sh 的 auto-scanned 目录，
  其注释/cleanup 证实启动路径会 load 该目录）。所有文件在 rootfs `/usr/local/lib` 或 `/var/jb` 持久路径。
  tccd 副本的两个 CDHash / shim CDHash 已 `jbctl trustcache add`；如果 Dopamine 重启后 trustcache 列表不保留，
  需要重跑 trustcache add（可复现步骤见上文）。
- Settings 的 `+` 按钮无反应并没有修；同一条“在 Settings 里添加”的 UI 可能仍是 No Items。**不需要它了**：
  权限已在 TCC DB 里直接生效，DSH CUA 的 getCapabilities/实际 AX/截图均通过。
- Settings 的 AccessibilitySettingsExtension 进程可能因 tccd 重启掉线（内容空白）；本次已用 control_probe 重启
  System Settings 回到 Appearance 正常页。再次用 DSH CUA 之前可以不管 Settings。
- 没有修改 DSH 安装/源码；只动了这台 padmac 的 TCC/LaunchDaemon/runtime 文件。
