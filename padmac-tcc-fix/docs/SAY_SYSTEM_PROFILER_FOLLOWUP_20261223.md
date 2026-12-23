# say 长等与 system_profiler reporter 调查（2026-12-23，round 27）

这两项在 round 26 的全量 probe 仍失败（say rc124、system_profiler 无数据）；本轮继续定位。

## say：120 秒仍卡住，只写了 4096-byte AIFF 头

`say -o /private/tmp/cua13_r41_say.aiff "Hello ... round 41"` 给 120s 超时：
外层 timeout 返回后 chroot 内的 `say` 仍是 orphan（PID 68270，etime 3:09），
手动 `kill -9` 清理。`timeout` 仍不能可靠回收 chroot 子进程。

被 kill 后的输出文件 `cua13_r41_say.aiff` 为 4096 bytes；`afinfo`：

```
File type ID:   AIFC
Data format:    1 ch, 22050 Hz, lpcm 16-bit big-endian signed integer
estimated duration: 0.000000 sec
audio bytes: 0
audio packets: 0
```

所以它只写了合法 AIFF header，从未产生音频数据。`afplay` 能打开该空文件 rc0 也符合
0 audio bytes。结论：say 仍等语音合成服务，**未修好**；问题不是“20s 不够”。

## system_profiler：reporter 完整但一个也没加载

- `DYLD_PRINT_LIBRARIES=1 system_profiler -listDataTypes`：stderr 36637 bytes / 306 行，
  没有任何 `.spreporter` 的路径被加载；stdout 仍只有 22 bytes 的 `Available Datatypes:` header。
- `/System/Library/SystemProfiler` 的 reporter 目录存在且结构完整。例如
  `SPApplicationsReporter.spreporter/Contents` 有 Info.plist、MacOS/SPApplicationsReporter
  (170432 bytes)、Resources/SPProperties.plist 与 lproj；`SPSoftwareDataType.spreporter`
  并没有对应 bundle（数据类型的命名可能不同）。
- `/private/var/root/Library/Preferences/system_profiler.plist` 只有
  `NSUseRemoteSavePanel = 0`，不像禁用 reporter 的开关；无 `/Library/Preferences/system_profiler.plist`。
- 为何 `system_profiler` 不加载这些 reporter 仍未确定；需要继续看它的 datatype 目录来源
  / reporter 协议。**未修好**。

本轮无持久改动（临时 AIFF 与 /private/tmp 的 sp 输出可忽略）。证据：`evidence/round41_*`；
脚本：`scripts/libmachook/round41_*`。
