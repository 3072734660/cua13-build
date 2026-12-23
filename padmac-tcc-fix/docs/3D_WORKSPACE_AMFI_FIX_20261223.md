# AMFI 0x20 启动失败修复记录（2026-12-23）

**结论：可以修。** 5 个已解压的第三方 app 已通过 padmac 自带的
`/var/jb/usr/macOS/bin/sign_installed.sh`（third-party-nonplatform profile）重签
并加入 trustcache，全部成功启动显示主窗口。

## 原因

这些 app 的官方签名在此 iPadOS 16.3.1 上被 AMFI 以
`unsuitable CT policy 0x20 for this platform/device, rejecting signature` 拒绝。
此前只试过 `codesign --force -s -`（无 entitlements / 无 trustcache），所以仍被拒绝。

padmac 的做法是：

- 给 app 主可执行文件合并 MacWS 兼容 entitlements（去掉 `platform-application`）；
- 给 framework/dylib 用空 ad-hoc 签名（非主镜像不能带 executable entitlements）；
- 对每个 Mach-O 的每个 slice 取 CDHash，`jbctl trustcache add`。

## 实际操作（在 iOS 宿主 shell，不是 chroot 内）

```bash
APP='/var/mnt/rootfs/private/var/root/Desktop/3d/apps/FreeCAD.app'
sudo cp -a "$APP" "$APP.pre-sign-backup"      # 可选：先备份
sudo /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh "$APP"
# 启动：
# /var/jb/usr/macOS/bin/macws_control_probe launch-path '/private/var/root/Desktop/3d/apps/FreeCAD.app'
```

日志：`/var/jb/var/mobile/round27_sign_*.log`。

## 结果

| app | 大小 | sign_installed 结果 | 启动验证 |
|---|---:|---|---|
| Betaflight Configurator | 26.3 MB | +trust 1 | 成功，窗口 + 中文选项页（`after_betaflight_launch.png`） |
| OpenSCAD | 177.9 MB | +trust 48 | 成功，“欢迎使用 OpenSCAD”窗口（`after_openscad_launch.png`） |
| QGroundControl | 712.8 MB | +trust 467，already 1 | 成功，Preferences/世界地图窗口（`after_qgc_crash_check.png`） |
| OrcaSlicer | 731.3 MB | +trust 71 | 成功，“欢迎使用 Orca Slicer”配置向导（`after_orca_launch.png`） |
| FreeCAD | 2339.4 MB | +trust 1773 | 成功，FreeCAD 26.3.0 Welcome to FreeCAD 窗口（`after_freecad_launch.png`） |

截图在 `/var/jb/var/mobile/round27_*.png` / 本机记录 `ipadpro/cua13_20261222/after_*_launch.png`。

## 注意

- 原先未修改的 app 备份为 `apps/<app>.pre-sign-backup`（如 FreeCAD 约 2.3GB，可删）。
- Trustcache 在重启后可能丢失（`sign_installed.sh` 的说明如此）；重跑该命令即可重新加入。
  ```
  sudo /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh /var/mnt/rootfs/private/var/root/Desktop/3d/apps
  ```
  这会遍历 apps 下的 app 与备份（备份如需保留原签名，不要把它们放在同一目标目录里）。
- QGroundControl 启动时 GStreamer 插件扫描 fork 的子进程有 SIGBUS 报告，但主窗口正常显示。
- FreeCAD 签名日志有 4 条 `ldid` 段错误（对应少数文件，未打印文件名），但 FreeCAD 主窗口已经成功打开。
- KiCad 目前仍是 DMG（`apps/_downloads/kicad-unified-universal-10.0.9.dmg`，解包约 8.3GB），本轮未解压/签名。
