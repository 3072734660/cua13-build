# 设置白屏已修复（2026-12-22）

接着上一份 `SETTINGS_WHITE_SCREEN_20261222.md` 的排查，本轮已让 System Settings 内容恢复。

## 最终根因修复

两条都必须做（缺一不可），均是对 **chroot rootfs 内路径** 的操作，不动宿主 iOS 的 `/private/var/mobile`：

1. **让 chroot 内 `/private/var/mobile` 路径可被 uid501 穿行**
   - 修复前：`/var/mnt/rootfs/private/var/mobile` 和 `.../Containers` 是 `drwx------ root wheel`（700）。
   - uid501 在 exec 时不能穿过它 → `Sandbox: hook..execve() killing … (err=13) failed to set container`。
   - 修复：用 `chmod 711` 给下面的目录加“可穿行”，并补上缺失的中间目录：
     ```
     /var/mnt/rootfs/private/var/mobile                 chmod 711 (was 700)
     /var/mnt/rootfs/private/var/mobile/Containers      chmod 711 (was 700)
     /var/mnt/rootfs/private/var/mobile/Containers/Data (new, 711)
     /var/mnt/rootfs/private/var/mobile/Containers/Data/PluginKitPlugin (new, 711)
     ```
   - 仅做这一步（还没有 alias）时，错误从 err=13 `failed to set container` 变为 err=2 `failed to set executable path`
     （证明 container 关卡已经通过，进入下一关）。

2. **vnode alias（补上仓库新版 `ensure_settings_extensions_runtime.sh` 中已有的那条）**
   ```
   ln -s /System /var/mnt/rootfs/private/var/mnt/rootfs/System
   ```
   - 这是仓库新版 `ensure_sandbox_system_vnode_alias` 的逻辑（设备上安装的脚本是旧版 586 行，没有它）。
   - 修复前：`rm -rf` 后仅 alias 存在时仍 `failed to set container`；alias 缺失时即便过了 container 也会卡在
     `(err=2) failed to set executable path`。两个一起才通过。

## 验证（实际）

- 重启 Settings 后：`macws_control_probe launch-path ...` 返回
  `ok=yes launched-pid=30681 message=已启动 system-settings，AppKit 窗口已进入 DisplayStream 列表`
  （此前都是 `ok=no … 30 秒内没有发布可捕获的 AppKit 窗口`）。
- **15 个 ExtensionKit 设置扩展进程存活**（Appearance、AppleIDSettings、Touch ID & Password、Family、
  PowerPreferences、HeadphoneSettingsExtension、FollowUp、GameController、VPN、Trackpad、ClassKit、
  Wallet、Mouse、CDs & DVDs、Classroom 等），不再是 exec 后立即消失。
- 截图 `final_settings_working.png` 中 Appearance 页面完整显示（外观/强调色/高亮色/侧栏图标大小/滚动条等）。
- 日志不再出现 `failed to set container` / `failed to set executable path`；RunningBoard 处出现
  `Setting client … as ready`、`viewBridge:` / `AppDrawing` assertion。

## A/B 记录（可复现）

| 状态 | 结果 |
|---|---|
| 原始（mobile 700、无 alias） | Appearance 等全部 err=13 failed to set container |
| 只加 vnode alias | 仍 err=13 failed to set container |
| chmod 711 + 手工镜像两个容器，无 alias | err=13 变成 err=2 failed to set executable path |
| chmod 711 + 镜像两容器 + alias | 15 个扩展进程存活、页面正常 |
| **chmod 711 + alias，无容器拷贝** | **仍正常**（最终采用的最小修复） |

- 试验中曾把 Appearance/Accessibility 的宿主 PluginKitPlugin 容器拷贝到 rootfs；后来证明**不必要**，
  已验证移走后仍正常，最终已删除该拷贝备份。最后 `Containers/Data/PluginKitPlugin` 保持空目录（711）。

## 还没做 / 注意

- **尚未重启整机验证**；这些是 rootfs 持久文件（权限 + symlink），重启应保留，
  但 `ensure_settings_extensions_runtime.sh` 的旧版脚本不会负责重建它们；若以后重装/恢复 rootfs 需重放。
  可重放脚本见 `apply_settings_whitescreen_fix.sh`。
- 无法用程序点选 Accessibility：`/usr/local/bin/open x-apple.systempreferences:...` 仍失败，报
  `NSOSStatusErrorDomain Code=-600 procNotFound`；Swift 的 NSAppleEventDescriptor `kAEGetURL` 直发
  System Settings PID 也是 -600。Settings 是由 hostd 启动（不在 iOS LaunchServices DB），不能当普通 app 送 URL。
  **需要用户手动在左侧点 Accessibility。**
- 现在 Settings 已经可用，可以手动：System Settings → Accessibility → 把 DSH Computer Use 加入允许列表
  （之后 DSH CUA 的 `getCapabilities` 才可能 accessibility=true）。
- 本修复没有动 DSH CUA helper / DSH 安装。上一轮 TCC 直接插行的实验已回滚，无残留。
