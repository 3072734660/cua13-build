# Spotlight round 63：mds SIGTRAP 根因是缺 DiskArbitration；加载 diskarbitrationd 后 mds/mds_stores 稳定，mdutil 仍 -400（2026-12-25）

**本轮恢复了 Spotlight 的 mds 服务，但仍未打开索引。** 上轮只记录了 mds 的
EXC_BREAKPOINT/SIGTRAP 栈；本轮加 `OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug` 做了一次
`KeepAlive=false` 的 one-shot mds 运行，拿到断言：

```
[MDSVolumeManager setUpDiskArb] (.../MDSVolumeManager.m:1459)
failed assertion -- Expected to be able to init DiskArb
```

根因就是 **DiskArbitration 未初始化**（当时 diskarbitrationd wrapper 未加载）。加载已有
`com.macwsguide.macos-diskarbitrationd` wrapper 后，mds 不再 trap。

## 1. 无 DiskArb 时的 mds 断言

- 原 mds wrapper（`round32_mds.plist`）只改 env debug + `KeepAlive=false`，单独运行一次：
  3 秒后 launchctl 状态 `- -5 com.macwsguide.macos-mds`，stderr 末行是上面的断言。
  证据：`round63_mds_debug_run.txt`（包含断言全文）、`round63_macos_mds_debug.err.txt`
  （最终 msd.err 副本）、`round63_mds_debug.plist`。
- mds 日志在断言前显示正常 Account DS count117、`com.apple.metadata.mds.xpcs XPC listener started`。
  该 crash 与 trustcache/importers 无关。
- 上一轮 round57 的 SIGTRAP 栈（`mds+0x39dfc → ... → -[MDSObject startupOnMain:group:]`）
  与这个 assertion 对应：mds 启动早期 `setUpDiskArb` 失败即 `__builtin_trap`。

## 2. 加载 diskarbitrationd → mds 稳定

1. `round63_load_diskarb_wrapper.sh`：`launchctl load
   /var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskarbitrationd.plist`（已有 plist，
   没有改内容）→ PID **20285** `/usr/libexec/diskarbitrationd` 运行。
2. 重跑 one-shot mds debug（同一 `round63_mds_debug_run.sh`）→ 3 秒后
   `20345 0 com.macwsguide.macos-mds`，`ps` 仍有 `/Support/mds`；stderr 不再出现
   `setUpDiskArb failed assertion`，最后到 `XPC listener started`。证明只缺 DiskArb。
3. 恢复原 mds plist（KeepAlive true）后正常 load：
   - `com.macwsguide.macos-diskarbitrationd` 20285
   - `com.macwsguide.macos-mds` **20596** (PID)
   - `com.macwsguide.macos-mds-index` **20636** (mds_stores PID)
   均 `0` exit status，约 45s 后仍 stable，`ps %cpu=0.0`。
   - `com.apple.diskarbitrationd` 系统 job 仍是 `- 0`（未运行），实际工作的是我们的
     `com.macwsguide.macos-diskarbitrationd` wrapper。
4. 最终状态（`round63_final_state.txt`）：三个 daemon 都在；`launchctl` no crash。

## 3. mdutil 仍 unknown / -400（未完全修好）

- `mdutil -s /`：`Error: unknown indexing state.`（**从 round57 的 “Spotlight server is
  disabled.” 前进一步到 round42 的状态**）。
- `mdutil -s -a`：无输出；`mdutil -i on /` → `Error: unable to perform operation. (-400)` +
  `Error: unknown indexing state.`（`round63_mdutil_try_enable.txt`）。
- `/.Spotlight-V100`、`/System/Volumes/Data/.Spotlight-V100` 仍不存在。
- 结论：mds 服务不再 disabled/SIGTRAP，但 volume 识别/索引状态仍 unknown，和 round42
  记录的 `/System/Volumes/Data -> ../..`、chroot 卷布局有关；本轮未解。
- 现在可以继续在 mds 运行时重试 mdutil / 看 mds 日志，或研究 mds 的卷识别接口所需挂载条件。
  不要再把 “mds 会 SIGTRAP” 当成独立问题——**保持 diskarbitrationd loaded 它就稳定**。

## 4. 当前状态与持久性

- 当前 loaded：opendirectoryd 13943（round56 起）、新加载的
  `com.macwsguide.macos-diskarbitrationd` 20285、`com.macwsguide.macos-mds` 20596、
  `com.macwsguide.macos-mds-index` 20636。`mdutil -i on` 仍旧 -400、无索引目录。
- 没有新建/修改 mds/diskarb 二进制或 plist；只 load 了既有 wrapper、临时 mds debug 一次
  后 restore 原 plist。trustcache 仍是之前 boot 的条目（本机未重启）。
- 重启后 trustcache 丢失；这些 wrapper 需要相关 CDHash 重新加 trust 后 load，且 mds 依赖
  DiskArb wrapper 先运行（否则会回到 -5 崩溃）。
- dscl/opendirectoryd 未受影响；`dscl . -list /Users` 仍 117 行；SpringBoard 84802 /
  uptime 15 天未变。
- 证据：`padmac-tcc-fix/evidence/round63_*`；脚本在 `scripts/spotlight/round63_*`。
