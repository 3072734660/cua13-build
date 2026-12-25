# system_profiler 无数据修复：52 个 reporter 的 arm64e CDHash 加入 trustcache（2026-12-25）

**已修好，实测真实数据。** 原来 `system_profiler -listDataTypes` 只输出 22 字节
`Available Datatypes:` 空 header；本轮把
`/System/Library/SystemProfiler/*.spreporter/Contents/MacOS/*`（含 XPC service 可执行）
的 **112 个唯一 CDHash** 加入当前 boot 的 trustcache 后：

- `system_profiler -listDataTypes` rc0，stdout **1082 字节**，列出完整 52 类 datatype；
- `system_profiler SPHardwareDataType` rc0，417 字节，返回 Hardware Overview（iPad Pro /
  J517xAP / 8 核 / 15.35 GB / Loader 版本等）；
- `system_profiler SPSoftwareDataType` rc0，371 字节，返回 macOS 13.4 (22F66)、Darwin
  22.3.0、Boot Volume、Computer Name、uptime 等（stderr 仅 csrutil 的 SIP retrieval 失败提示）。

## 1. 之前的状态与为什么没查出来

[SAY_SYSTEM_PROFILER_FOLLOWUP_20261223.md](SAY_SYSTEM_PROFILER_FOLLOWUP_20261223.md)（round 27）
已记录：reporter bundle 目录结构完整，但 `DYLD_PRINT_LIBRARIES=1 system_profiler
-listDataTypes` 306 行里没有任何 `.spreporter` 加载；stdout 仍只有 22 字节。
当时没有加 trustcache，也没有看 reporter 的 CDHash。

本轮基线（round54_system_profiler_probe.txt）：
- `/usr/sbin/system_profiler` 是 universal：x86_64 + **arm64e** executable；
- 52 个 `.spreporter`，`find .../Contents/MacOS` 有 56 个可执行文件（含 XPC service）；
  样本 `SPApplicationsReporter` 是 x86_64 + arm64e bundle；
- `SPApplicationsReporter` 的 `ldid -h` 报两个候选 CDHash：
  `cb04d3611be9edba9a976e1d289b9ae0774e4ace`、
  `d0cc3f1063d49dc290b5c6e78262238ddc72a513`；`jbctl trustcache info | grep -ic` 都为
  **0**（不在 trustcache）。
- 原签名是 Apple Code Signing CA → Software Signing → Apple Root CA；不是 app 签名被篡改，
  是没有被 iOS 的附加 trustcache 接受。`system_profiler` 主进程是 arm64e，可加载 arm64e
  reporter；但 dlopen 被 AMFI 拒绝，所以 reporter 不运行、datatype 列表为空。
  与上一轮 csparser 插件 -50→0 的根因同类。

## 2. 修复操作（只改当前 boot 的 trustcache，不改任何文件）

```bash
TMP=/var/mobile/r54_sp_hashes.txt
: > "$TMP"
find /var/mnt/rootfs/System/Library/SystemProfiler -path '*/Contents/MacOS/*' -type f |
while IFS= read -r f; do
  ldid -h "$f" 2>/dev/null | sed -n 's/^CDHash=//p' >> "$TMP"
done
sort -u "$TMP" -o "$TMP"            # raw_unique_hashes = 112
while IFS= read -r h; do jbctl trustcache add "$h"; done < "$TMP"  # added=112 fail=0
```

- 可重放脚本：`scripts/system_profiler/round54_sp_trust_add.sh`；全量 hash 清单：
  `evidence/round54_sp_hashes.txt`（112 行，sha256 可在仓库里核对）。
- `jbctl_add_success=112 fail=0`。加载的 56 个 Mach-O 中部分 universal 的 arm64e /
  x86_64 两个 slice 各有一个 CDHash，所以唯一数 112（56×2）；加入后样本两 hash 的
  trustcache 查找均为 1。
- 没有改 `system_profiler`、reporter、Info.plist、偏好设置；没有重启/respring，也没有
  动 SpringBoard/RunningBoard。trustcache 立即生效，无需重启 daemon。

## 3. 修复后实测

`round54_sp_retest.txt`：

```
list_rc=0
1082 /private/tmp/sp54b_out.txt    0 /private/tmp/sp54b_err.txt
Available Datatypes:
SPParallelATADataType
SPUniversalAccessDataType
...
SPHardwareDataType
SPStorageDataType
SPUSBDataType
...
```

`round54_sp_realdata.txt`（序列号/UDID 在签入版本已脱敏）：

```
system_profiler SPHardwareDataType   # rc0, 417 bytes
Hardware:
  Hardware Overview:
    Model Name: iPad Pro
    Model Identifier: J517xAP
    Chip: Unknown
    Total Number of Cores: 8 (4 performance and 4 efficiency)
    Memory: 15.35 GB
    OS Loader Version: 8419.82.1
    ...
    Provisioning UDID: <redacted>

system_profiler SPSoftwareDataType    # rc0, 371 bytes
Software:
  System Software Overview:
    System Version: macOS 13.4 (22F66)
    Kernel Version: Darwin 22.3.0
    Boot Volume: Data
    Boot Mode: Normal
    Computer Name: my-wjh-ipadpro
    User Name: System Administrator (root)
    Secure Virtual Memory: Enabled
    System Integrity Protection: Disabled
    Time since boot: 15 d, 2 h, 10 min
stderr: csrutil: failed to retrieve system integrity configuration ... (nonfatal)
```

因此 `system_profiler` 已从“无 reporter、空数据”修复为“全部 reporter 加载、硬件/软件
profile 返回真实数据”。

## 4. 重启后重现与回滚

- trustcache 是 volatile：**重启后会丢**。重启后运行
  `sudo /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh` 执行
  `round54_sp_trust_add.sh` 的处理逻辑即可（脚本在宿主 shell 运行，找 rootfs 下的 56 个
  reporter，重新 `jbctl trustcache add`；全部幂等，已存在会直接成功）。或直接用
  `evidence/round54_sp_hashes.txt` 中 112 个 hash 逐个 `jbctl trustcache add`。
- 回滚：trustcache 不能在本 boot 删除；重启自然消失。没有任何持久配置文件被改。
- 证据（`padmac-tcc-fix/evidence/`）：
  `round54_system_profiler_probe.txt`、`round54_sp_trust_probe.txt`、
  `round54_sp_trust_add.txt`、`round54_sp_hashes.txt`、`round54_sp_retest.txt`、`round54_sp_list_full.txt`、
  `round54_sp_realdata.txt`。
- 脚本（`padmac-tcc-fix/scripts/system_profiler/`）：
  `round54_system_profiler_probe.sh`、`round54_sp_trust_probe.sh`、
  `round54_sp_trust_add.sh`、`round54_sp_retest.sh`、`round54_sp_realdata.sh`。

