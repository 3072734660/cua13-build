# padmac: OrcaSlicer 首次配置向导白屏、无法关闭（2026-12-23）

设备 iPad13,5 / iPadOS 16.3.1，padmac（Ventura 13.4 22F66）。
OrcaSlicer 2.5.4 已按 [3D_WORKSPACE_AMFI_FIX_20261223.md](3D_WORKSPACE_AMFI_FIX_20261223.md)
的 sign_installed.sh 方式签名并可启动。

## 现象

- 20:20:40 OrcaSlicer（PID 99308）启动；20:20:49 日志出现 `run wizard...`、
  `GuideFrame before ShowModal`，随后屏幕一直停在“配置向导”窗口。
- 窗口没有关闭按钮（无红色 X），白屏/或欢迎页没有可用的关闭途径，已挂了约 1 小时 41 分。
- 进程没有死：`Backup` 任务每 10 秒继续写日志；`sample` 显示主线程正常在
  AppKit run loop。因此不是进程崩溃，是**没有退路的 modal 向导**。
- 首次（19:25）向导是正常的欢迎页（有“开始”按钮）；点了“开始”后进入的
  向导页变成白色无内容，这是不能继续的卡点。

截图：`evidence/round29_screen_now.png`（卡住的白屏向导）。
日志片段：`evidence/orcaslicer_wizard_lines.txt`。

## 原因（OrcaSlicer v2.5.4 源码）

`src/slic3r/GUI/GUI_App.cpp`：

```cpp
bool GUI_App::config_wizard_startup() {                       // ~line 10220
    if (!m_app_conf_exists || preset_bundle->printers.only_default_printers()) {
        run_wizard(RunReason::RR_DATA_EMPTY);                 // ~line 10224
        return true;
    }
    ...
}
```

`run_wizard()`（~line 10034）读取 `app_config->get("firstguide", "finish")`：

```cpp
std::string strFinish = wxGetApp().app_config->get("firstguide", "finish");
long        pStyle    = wxCAPTION | wxCLOSE_BOX | wxSYSTEM_MENU;
if (strFinish == "false" || strFinish.empty())
        pStyle = wxCAPTION | wxTAB_TRAVERSAL;                 // ~line 10037, no close box
```

此时 `OrcaSlicer.conf` 里：

- 没有 `firstguide` 段 → 没有关闭按钮（`pStyle` 无 `wxCLOSE_BOX`）。
  上游 issue #15678 也记录了 first-run window 无 close box。
- `presets.machine = "Default Printer"` → `only_default_printers()` 为 true
  （它遍历可见 preset，只有名字不以 `Default` 开头的 preset 存在才返回 false）
  → 即使 `firstguide.finish=true`，**每次启动仍会再次调用向导**。

上游链接：
- <https://github.com/OrcaSlicer/OrcaSlicer/blob/v2.5.4/src/slic3r/GUI/GUI_App.cpp>
- <https://github.com/OrcaSlicer/OrcaSlicer/issues/15678>

## 实际处理

1. `sudo kill -TERM 99308`：进程正常退出，窗口消失。
2. 备份：
   `~/Library/Application Support/OrcaSlicer/OrcaSlicer.conf.pre-firstguide-fix-20261223.bak`
3. 在 `OrcaSlicer.conf` 根加：
   ```json
   "firstguide": { "finish": true }
   ```
   重启验证：向导窗口左上角**出现红色关闭按钮**（`pStyle` 分支生效）。
4. 为了让向导不再自动弹，曾尝试把 `presets.machine` 设为
   `Bambu Lab A1 mini 0.4 nozzle`（wizard 缓存 `profile.machine` 里确有这个名字）。
   重启后 OrcaSlicer 又把它改回 `Default Printer` —— 没有匹配到已加载的可见
   printer preset，`only_default_printers()` 仍为 true。此路不通，**未持久化**。
5. 验证完关闭按钮后终止了测试实例；最终截图 `evidence/round29_after_final_kill.png`
   是干净的桌面（Finder “桌面”窗，六个文件夹），没有 OrcaSlicer 进程/窗口。

## 当前状态与后续

- 卡住的白屏向导窗口已不再显示（进程已结束）。现在屏幕干净。
- 下次启动 OrcaSlicer 仍会因为 `presets.machine` 是 `Default Printer` 再弹向导；
  但 `firstguide.finish=true` 已经让它**有红色 X 可关**，不会再出现“没有关闭按钮”的死局。
- 要永久不弹：在向导里真的选择一台打印机并完成配置，或让 preset bundle
  里有 visible 的非 Default printer preset。
- 不能把“没选打印机”伪装成已选（试过会被重置）；这需要走 OrcaSlicer 自己的
  preset 加载/选择流程。

## 相关 conf 位置

- conf：`/private/var/root/Library/Application Support/OrcaSlicer/OrcaSlicer.conf`
  （chroot 外：`/var/mnt/rootfs/private/var/root/Library/Application Support/OrcaSlicer/`）
- 引导缓存：`.../OrcaSlicer/cache/wizard_profile_data.json`
- 日志：`.../OrcaSlicer/log/debug_*.log.0`
