# libmachook CFSTR 修复后全量回归（2026-12-23，round 26）

重新跑了 `round30_compat_probe.sh`（设备 iPad13,5 / iPadOS 16.3.1）。本轮没有新的代码修复；
结果用于确认上一轮重建 libmachook 的修复面，以及剩余清单。

## 通过 / 仍失败

| 项目 | 修复后结果 |
| --- | --- |
| Perl | rc0（`/usr/local/bin/perl`, MacPorts 5.34.3） |
| Ruby | rc0；stringio 也可用 |
| osascript 1+1 / Finder | rc0；`return 1+1` 与 Finder 名可用 |
| osascript → System Events | **仍 rc1，-10810** |
| security default-keychain | rc0 |
| mdutil -s / | 仍 `Error: unknown indexing state.`（不再是 server disabled，但索引未启用） |
| diskutil | rc0，真实输出 `/dev/disk0` 等 |
| hdiutil info | rc0；**hdiutil create 仍 rc1 “设备未配置”** |
| networksetup -getinfo Wi-Fi | **rc0**（DHCP / IPv6 Automatic / Wi-Fi ID） |
| dscl | **仍 rc70 eServerError** |
| system_profiler | **仍无数据**（-listDataTypes 输出 22 bytes只含 header；SPSoftwareDataType 0 bytes） |
| say | **仍 rc124 超时** |
| dscacheutil | rc0，hosts 正常输出 |
| afplay | rc0 |
| sudo | rc0，uid 0 |
| git / xcrun | rc0 |

另外 `diskutil list` / `diskutil info disk0` 已由上一轮验证，连续 3 次 info 无新 crash。

## Keychain 写复测（修复后）

在 libmachook 修复后重试 `security add-generic-password -s cua13.r26.test ...`：
15s 超时后仍卡住，留下 orphan `security` PID 67753（被 `kill -9` 清理）；
`find-generic-password` 返回 rc44 / not found，没有成功写入。
新的 `securityd-2026-12-24-002454.ips` 仍是 EXC_CRASH/SIGABRT、主线程
`_dispatch_once_callout → __pthread_kill` 的同一栈。Keychain 写仍未修好。

## 剩余与下一步

尚未关闭的主要项：Keychain 写入、Spotlight 索引状态、hdiutil create、dscl/opendirectoryd、
say、system_profiler、System Events。刚修复的 diskutil/networksetup（核心命令）保持正常。
本轮无持久配置改动；只新增测试产生的 securityd crash 报告。

证据：`evidence/round40_*`；脚本：`scripts/libmachook/round40_*`（probe 复用 `round30_*`）。
