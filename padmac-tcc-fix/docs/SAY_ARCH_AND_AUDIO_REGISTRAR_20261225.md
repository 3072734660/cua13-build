# say round 60：澄清 arm64e 选择；legacy voice 也 TTSAQ err -50；AudioComponentRegistrar wrapper 无改善已回滚（2026-12-25）

**仍未修好 say。** 本轮澄清了上轮一个关键误解、测了 legacy 声音（Fred/Albert）并尝试补
macOS `AudioComponentRegistrar` XPC 服务；新服务能运行但 `say` 仍 lookup No such process，
TTSAQ 仍 err -50，输出仍 0 音频字节。wrapper 已卸载删除；只新增两个当前 boot trustcache hash。

## 1. arm64e 选择：run_bash 本环境已选 arm64e；不是没切 slice

`round60_arch_check.txt` 用 ctypes 调 `_dyld_get_image_header(0)` 读取自身 Mach header：

- venv Python (`.../llm-tools/venv/bin/python`) 实际运行 **cputype=0x0100000c,
  cpusubtype=0x00000000（arm64）**，因为该 Python fat binary 只有 x86_64+arm64 两片，没有 arm64e。
- 这解释了为什么上一轮用 Python subprocess 调的 `say` 看似可能跑 arm64，但是
  `round60_build_arch_helper.txt` 用 AppleClang 编了一个 **[arm64, arm64e] universal** 小 C
  程序，读自身 Mach header：
  - 直接运行：cpusubtype=**0x80000002 (arm64e)**
  - `arch -arm64e`：0x80000002
  - `arch -arm64`：也仍是 0x80000002（本环境 arch 命令没能把它降到 arm64）
- `say` 自身 fat binary 含 arm64e slice（见 round59 `file` 输出），所以在 run_bash 下它本来就
  会选 arm64e。上一轮 `arch -arm64e say` 的重复失败不是“没切到 arm64e”；显式再套 arch 同样无效。
- `hw.cputype=0x0100000c`、`hw.cpusubtype=2`，`uname -m=iPad13,5`（chroot uname 行为）。

## 2. legacy voices：Fred / Albert rc0 快速返回但 TTSAQ 失败，0 音频

`round60_say_voices.txt` 列出 voice：包含了 legacy/novelty voice，如 Fred、Albert、Junior、
Ralph、Kathy、Bad News 等。对 Fred/Albert 做同样的 Python subprocess 8s timeout 测试
（`round60_run_say_voices_test.txt`、`round60_say_*_stderr.txt`）：

- **Fred/Albert 都在约 0.6s 返回 rc0**，不再像默认 Samantha 等语音超时；
  `No speech service` 0 次。
- 但仍 `missing compatible architecture` **20 次**，Maui/Siri/AXSpeechImplementation 还是加载失败；
  `AudioComponentRegistrar` lookup No such process 2 次。
- 新的明确错误：
  ```
  [AXTTSCommon] TTSAQ: failed to start with err -50
  [AXTTSCommon] TTSAQ: Failed to start on attempt 1 / 2 / 3
  [AXTTSCommon] VoiceProvider: Failed to start audio player.
  ```
- `round60_afinfo.txt`（Fred 输出）：
  ```
  4096 /private/tmp/r60_say_Fred.aiff
  4096 /private/tmp/r60_say_Albert.aiff
  File type ID: AIFC
  Data format: 1 ch, 22050 Hz, lpcm ...
  estimated duration: 0.000000 sec
  audio bytes: 0
  audio packets: 0
  ```
  所以 rc0 **不代表成功**，只是快速失败没有音频；文件仍只有 4096B 头。

## 3. 尝试补 AudioComponentRegistrar（未改善，已回滚）

`round60_audio_registrar_find.txt`：rootfs 有

- `/System/Library/Frameworks/AudioToolbox.framework/AudioComponentRegistrar`（167,584 B，
  x86_64+arm64e，CDHash `b286a57e3b532e7c5a8b54ab55a0ed3207ea9e0a`（arm64e 候选）与
  `fcbb077ed11a81a2c43322cd626c21f0d245f7fe`（x86_64 候选））
- `/System/Library/LaunchDaemons/com.apple.audio.AudioComponentRegistrar.daemon.plist`：
  ProgramArguments=`[.../AudioComponentRegistrar, -daemon]`，MachServices=
  `com.apple.audio.AudioComponentRegistrar`；LaunchAgent 版本不带 `-daemon`、另声明
  `AudioComponentPrefs`。
- 当前该服务没有 loaded（launchctl 无该项）。

做法（`round60_load_audio_registrar.sh`）：把两个 CDHash 加 trustcache（都 rc0，当前 boot），
建 `com.macwsguide.macos-audio-component-registrar` 临时 wrapper：launchdchrootexec 目标
`AudioComponentRegistrar -daemon`，MachServices 主服务，KeepAlive=false。

结果：
- load rc0，PID **18573** 运行（`AudioComponentRegistrar -daemon`），err 只有 helper 启动行。
- 重跑 Fred/Albert：仍 4096B、missing_arch 20、**AudioComponentRegistrar lookup No such process
  仍 2 次**、TTSAQ err -50 三次；AFINFO audio bytes 0（`round60_say_Fred_after_registrar_stderr.txt`）。
- 给 wrapper 临时加 `OS_ACTIVITY_DT_MODE=YES OS_ACTIVITY_MODE=debug` reload（PID 18762），
  stderr 仍只有 launchdchrootexec 两行，无更多报错；等数分钟重试 Fred 仍相同
  （`round60_run_say_voices_test_after_wait.txt`）。
- 结论：wrapper 进程能运行，但客户端依然 lookup 不到该 Mach 服务（未成功 check-in / 可能
  iPadOS 上 macOS AudioComponentRegistrar 的 bootstrap 机制不匹配）；TTSAQ err -50 未改变。
- **已回滚**：`round60_unload_audio_registrar.sh` unload 并删除安装的 wrapper plist；当前
  launchctl 无 AudioComponentRegistrar/macws audio wrapper，无残留进程。两个 CDHash 仍留在
  当前 boot trustcache（无法单独移除，重启即失效；无害）。
- 没有动 `AudioToolbox`/speech 二进制或原 plist；没有改 Apple 系统文件。

## 4. 当前状态与下一步

- `say` 仍不可用：默认 voice 超时；legacy Fred/Albert 0.6s rc0 但 0 audio bytes（TTSAQ -50）。
- 当前唯一 macwsguide wrapper 仍是 opendirectoryd PID 13943；回滚后 `dscl . -list /Users`
  仍 117 行（`round60_unload_audio_registrar.txt`）；SpringBoard/uptime 未动。
- 下一步候选：
  1. 查 `AudioComponentRegistrar` 为什么运行却没 check-in：用 `launchctl print` 看
     `com.macwsguide...` job 的 MachServices 端口状态；试 agent 版（不带 `-daemon`）或原始 label；
     也可能是它的 checkin 依赖某 XPC bootstrap 名被 libmachook 重命名。
  2. TTSAQ -50（paramErr）可能独立于 AudioComponentRegistrar：查 AXTTSCommon 怎么创建
     AudioQueue / 音频输出组件；若受 macOS audio HAL 缺失影响，接外放也未必能修。
  3. TTSPlugins 的 missing-compatible-arch 仍未解释（二进制确实有 arm64e 片、进程也是 arm64e）；
     可能和 macOS 平台 tag / arm64e caps 有关，需要看 `LC_BUILD_VERSION` 和 dyld 代码或
     padmac 是否对 load commands 做了 platform 兼容 patch。
- 证据：`padmac-tcc-fix/evidence/round60_*`，主要 `round60_arch_check.txt`、
  `round60_build_arch_helper.txt`、`round60_say_voices_test.py`、`round60_run_say_voices_test*.txt`、
  `round60_say_Fred_stderr.txt`、`round60_say_Albert_stderr.txt`、
  `round60_say_Fred_after_registrar_stderr.txt`、`round60_afinfo.txt`、
  `round60_load_audio_registrar.txt`、`round60_reload_audio_registrar_debug.txt`、
  `round60_unload_audio_registrar.txt`；脚本和 plist 在 `scripts/speech/round60_*`。
