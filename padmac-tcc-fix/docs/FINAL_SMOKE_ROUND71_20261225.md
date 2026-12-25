# round 71 全系统回归 smoke：已修核心项仍正常；未解项维持（2026-12-25）

在大量 daemon / trustcache 试验之后做一次回归（`round71_regression_smoke.txt`、
`round71_after_smoke_recheck.txt`、`round71_default_perl_ruby_recheck.txt`）。
为保护已修项，先记录环境和结果，不把错误的 `/usr/bin/*` 旧入口失败当回归。

## 系统

- uptime 15 天 2:48；SpringBoard 84802（19:05:28）；securityd 6640（48:45）。
- 4 个自定义 daemon：opendirectoryd 23418、diskarbitrationd 23655、mds 23723、
  mds_stores 23743（round67 恢复后的 PID）。launchctl 还出现
  `com.macwsguide.macos-locationd` PID26001（**本轮未加载该 plist**，可能 watchdog 自动）；
  load average 9.1–11.1，较高。

## 已修核心项（默认入口）

- `dscl . -list /Users` rc0 → **117 行**（脚本用 Python splitlines 读 dscl 输出的文件；
  smoke 第一版管道到 `wc` 时 `wc` 出现一次 `MACWS-JIT authorization failed` abort，重试后
  wc 正常；这是瞬时异常，dscl 本身 rc0）
- `dscacheutil -q user` 936 行；`system_profiler SPHardwareDataType` 417 B；
  `networksetup -listallhardwareports` 23 行；
  `/usr/bin/osascript -e 'return 1+1'` → 2；
  `mlx` → `0.29.3 Device(cpu,0) metal_available False`。
- Perl/Ruby 必须走默认 PATH（修复入口）：
  - `command -v perl` → `/usr/local/bin/perl`；`perl -e print 42` → 42，JSON::PP ok；
  - `command -v ruby` → `/usr/local/bin/ruby`；42、StringIO `xyz` ok。
  - 硬编码 `/usr/bin/perl`（旧 Perl 5.30 arm64e 依赖）与 `/usr/bin/ruby`(旧)仍会报
    arm64e 兼容问题 —— 这是修复前原入口，**不是本轮回归**；README 应一直用默认命令名。
- 未在本次 smoke 重新 launch Calculator 等 GUI 项；已有更早的验收文档。

## 仍未解（符合 round53 summary）

- `mdutil -s /` → `Error: unknown indexing state.`。
- `diskutil list` rc1（DiskManagement client Server not available）；hdiutil 同前。
- Keychain/say/System Events process -600 未重测，状态与 round53 summary 一致。

## 异常记录

- 一次 `wc` 和此前 `cc` 出现 `MACWS-JIT authorization failed ... Assertion failed:
  (isJITEnabled()) ... Abort trap 6`；重试 `wc`、后续 perl/ruby 均正常，原因未查；可能和
  load average 高/watchdog/alloc 服务有关。高负载与 `com.macwsguide.macos-locationd`
  的出现时间相近；本轮没有 load该plist，不把它归因于已做改动。
- 无新 trustcache、无系统文件修改；daemon PID未变。

## 证据

`padmac-tcc-fix/evidence/round71_regression_smoke.txt`、
`round71_after_smoke_recheck.txt`、`round71_default_perl_ruby_recheck.txt`；
脚本 `scripts/spotlight/round71_*`。
