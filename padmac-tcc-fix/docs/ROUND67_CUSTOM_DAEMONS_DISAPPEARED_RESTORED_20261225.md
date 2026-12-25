# round 67：自定义 daemon jobs 意外全部消失（未重启），已恢复；bootstrap_look_up 测试编译失败（2026-12-25）

## 1. 现象：未重启但装载态被清空

round66 结束时（22:0x）launchctl 还有 opendirectoryd 13943 / diskarb 20285 /
mds 20596 / mds_stores 20636。随后 round67 先尝试编译 bootstrap_look_up 测试（`cc` 出现
新的 `MACWS-JIT authorization failed ... requested=0 ... isJITEnabled assertion failed`，
cc abort rc134，bin 未生成）。紧接的 `launchctl list` / ps 显示：

- **自定义 opendirectoryd、diskarbitrationd、mds、mds_stores jobs 全部不在**；
- 只有 `- 0 com.apple.diskarbitrationd` 系统 job 残留；
- uptime 仍 **15 天 2:43**、SpringBoard PID **84802**、securityd PID **6640** 均未变
  → **不是重启/respring**；
- trustcache 未清：`jbctl trustcache info | grep 8b31...` 仍为 1；
- 同时出现新 `com.macwsguide.watchdog` PID 22145（20:?? 之后才见）。原因未查明：
  可能是 watchdog 或 macws 框架在 JIT auth 失败/其他事件后清理了外部 job，也可能在
  round66 后已发生、round67 第一次查到。没有证据说我们的 load/unload 误伤（当时只
  load 了 diskmanagementd 并 unload 同一路径，round66 只读 print/ls）。**记录为不稳定事件，
  后续需监控，不应声称这些 daemon 会一直保持 loaded。**

## 2. 已恢复（release 当前 boot 状态）

`round67_restore_daemons_after_unload.sh`（按依赖顺序重新 load 既有 plist）：

1. `com.macwsguide.macos-opendirectoryd` → **PID 23418**，`dscl . -list /Users` rc0，
   117 行 / 1272 B，stderr 0（`round67_restore_daemons_after_unload.txt`）。
2. `com.macwsguide.macos-diskarbitrationd` → **PID 23655**（先 load，避免 mds 缺 DiskArb）
3. `com.macwsguide.macos-mds` → **PID 23723**；`com.macwsguide.macos-mds-index` →
   **mds_stores PID 23743**。

恢复后 18s 检查（`round67_final_state.txt`）：
- launchctl 有 4 个 job，状态 0；ps 对应 4 个进程（opendir 23418、diskarb 23655、
  mds 23723、mds_stores 23743）；没有 diskmanagementd。
- `mdutil -s /` 仍 `Error: unknown indexing state.`；mds.err 75,417 B
  （追加日志）；SpringBoard 84802 / uptime 15天 2:44 未变。
- 未新增 trustcache、未修改 plist/系统文件。

## 3. bootstrap_look_up 测试未完成

`round67_bootstrap_lookup.c` 已写/上传，计划用 mach `bootstrap_look_up` 对
`com.apple.diskmanagementd`（以及工作正常的 opendirectoryd libinfo、当前不存在的
AudioComponentRegistrar）做正/负对照。**cc abort 134（JIT authorization assertion）**
是在本轮编译时新出现的，未能生成测试二进制（`round67_bootstrap_lookup_test.txt`）。
未得到 lookup 结果，不能据此判断 `Server not available` 原因。该编译失败是否与 job 消失
同因为 watchdog 行为，未解。

## 4. 当前步骤/下次

- 先确认 4 个恢复进程仍 running；若再次消失，可再次执行
  `round67_restore_daemons_after_unload.sh`（trustcache 还在时即可恢复 dscl/mds）。
- 若要重试 bootstrap_look_up，先确认 cc/JIT auth 稳定，或用已编译好的测试二进制/重试编译；
  不要去改动工作正常的 opendirectoryd。
- 结论：本轮没有新修好项；**自定义 daemon 装载态不可假定持久**。记录恢复脚本/PID。

## 5. 证据

`padmac-tcc-fix/evidence/round67_*`；脚本 `scripts/spotlight/round67_*`（恢复脚本）
与 `scripts/diskutil/round67_bootstrap_lookup*`（未编译成功的测试源）。
