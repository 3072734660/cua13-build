# say round 78：AudioComponentRegistrar 原 label + -daemon 仍失败；另有 macosbooter 同名实例已在运行（2026-12-25）

**仍未修好 say。** round74 的 diskutil 突破说明原 label 很关键，因此补试此前没试过的组合：
**原 label `com.apple.audio.AudioComponentRegistrar` + daemon 模式 `-daemon`**
（round60 是自定义 label+daemon，round62 是原 label+agent 无-daemon，均失败）。

## 结果

- 测试前发现 `launchctl list` 已有：
  ```
  25472 0 com.apple.macosbooter.audio.AudioComponentRegistrar
  ps: 25472 ... /System/.../AudioToolbox.framework/AudioComponentRegistrar -daemon
  ```
  **该 job 不是我加载的**（本轮脚本未 load 此 label；etime 8:49，可能由 watchdog/系统自动
  在 diskutil 修复后启动）。本轮没有动它。
- 将 `round78_audio_registrar_applelabel_daemon.plist`（原 label、MachServices main、-daemon、
  KeepAlive=false）load 成功后：新增 PID30389 同一 executable `-daemon`，与 25472 并存。
- 重跑 Fred/Albert：
  - Fred rc0，AIFF 仍 4096B；stderr 83,668 B、`missing_arch` 20、no_service 0；
  - Albert rc0，4096B；stderr 73,807 B、missing_arch 20。
  - 仍没有任何音频数据（此前 `afinfo` 0.000 sec/0 audio bytes；同路径输出不变）。
- after state：25472 (macosbooter) 和我们 30389 (original) 同时 running。
- 清理：unload 我们的 P（rc0）、rm P（rc0）；之后 `launchctl list` 仍有
  `25472 com.apple.macosbooter.audio.AudioComponentRegistrar`。
  没有动 25472；也未改其他 daemon（diskutil/diskmanagementd 等不受影响）。
- **结论**：原 label + -daemon 也未能让 say 找到 AudioComponentRegistrar / 产生音频；
  叠加多个同名实例也无效。TTSPlugins 的 missing-arch 和 TTSAQ -50 仍是更底层阻塞。
  新出现的 macosbooter 同名实例的原因未查（本轮未加载它）。

## 证据

`padmac-tcc-fix/evidence/round78_audio_registrar_applelabel_daemon.txt`；
脚本/plist 在 `scripts/speech/round78_*`。
