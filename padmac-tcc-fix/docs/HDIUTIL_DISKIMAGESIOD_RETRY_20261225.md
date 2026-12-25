# hdiutil round 69：diskarb 稳定后重试 diskimagesiod wrapper 仍 -9；create 仍 Device not configured（2026-12-25）

**仍未修好 hdiutil create。** round43 时 diskimagesiod wrapper load 后立即 -9，hdiutil
create 仍 Device not configured，之后回滚。现在 diskarbitrationd 已稳定运行（mds 也靠它恢复），
本轮重试同一个旧 wrapper，看条件是否改变。

## 结果

- 用旧 `round43_load_diskimagesiod.sh`：`/var/mobile/round43_com.macwsguide...plist`
  仍在，复制到 `/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.macos-diskimagesiod.plist`，
  load rc0。
- launchctl 立刻回到 `- -9 com.macwsguide.macos-diskimagesiod`（反复重启，stderr 不断
  `launchdchrootexec target=/usr/libexec/diskimagesiod ...`），**没有 running PID**；
  系统 job `com.apple.diskimagesiod` / `.ram` 依旧 `- 0`。
- `hdiutil create -size 5m -fs HFS+ -volname CUA13R43 /private/tmp/cua13_r43_test.dmg`
  仍 **rc1 `hdiutil: create failed - Device not configured`**，dmg 未产生。
- 说明 diskarbitrationd 稳定没有改变 diskimagesiod 的 -9 结果；比 round43 只确认了
  “不是缺 DiskArb”这一排除项。

## round76 补充排除：trustcache 仍在

`round76_check_diskimages_trust.txt`：`ldid -h /usr/libexec/diskimagesiod` 的 arm64e CDHash
`635d7900…` 仍能在 `jbctl trustcache info` 中命中 1；所以 round69 -9 **不是缺 trustcache
/ AMFI 代码签名拒绝**。同 round74：即使用原 label `com.apple.diskimagesiod` 也 -9。
-9 仍原因不明。系统 jobs 恢复后仍 `- 0` 未运行。

## 回滚与当前状态

- 执行既有 `round43_rollback_diskimagesiod.sh`：unload rc0，plist 已删除（ls No such file），
  `/usr/libexec/diskimagesiod` 与 pre-sign 备份 sha 仍相同（未改二进制）。
- 当前四个基础 daemon 仍在：opendirectoryd 23418、diskarbitration 23655、mds 23723、
  mds_stores 23743；系统 diskimagesiod jobs 为未运行。
- 无新 trustcache、无新系统文件修改。
- 证据：`padmac-tcc-fix/evidence/round69_diskimagesiod_retry.txt`、
  `round69_diskimagesiod_rollback.txt`、`round69_state.txt`。
- 下一步：需查 diskimagesiod -9 的 launchd termination reason（OS_REASON_EXEC）和 crash
  report；即使 hdiutil 要依赖磁盘服务，当前 diskmanagementd 的 XPC server not available
  仍是更底层 blocker。
