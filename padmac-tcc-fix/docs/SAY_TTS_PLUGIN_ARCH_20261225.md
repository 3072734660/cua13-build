# say / TTS round 59：定位到 TTS plugin 的 arm64e 兼容性失败 + 缺 AudioComponentRegistrar（2026-12-25）

**本轮仍未修好 `say`，但把之前“无音频、只写 4096B AIFF、120s 超时”的现象缩小到具体
服务/插件失败。** 没有改系统文件或 trustcache；所有测试 `say` 进程都由 Python subprocess
timeout 杀掉，无残留。

## 1. 测试方式

round27 的 `timeout` 是宿主包住 run_bash，`say` 子进程成为 orphan。本轮改成 chroot 内
Python venv 的 `subprocess.run(..., timeout=8)` 统一 kill 并收集输出：

- 第一轮：普通 `Popen(['/usr/bin/say', '-o', out, ...])`，带
  `DYLD_PRINT_LIBRARIES=1 OS_ACTIVITY_DT_MODE=YES`；
- 第二轮：显式 `/usr/bin/arch -arm64e /usr/bin/say ...`，并把完整 stderr 保存到
  `/private/tmp/r59_say_arm64e_stderr.txt`（115,402 B，已收回 evidence）。
- 两次都在 8.4s 被 kill（仍未生成音频数据），AIFF 仍 4096 B。

## 2. 关键日志（round59_say_arm64e_stderr.txt / round59_run_say_arm64e.txt）

```
[loading] Error loading /System/Library/TTSPlugins/MauiTTSSpeechBundle.speechbundle/Contents/MacOS/MauiTTSSpeechBundle (94):
dlopen(...): tried: '.../MauiTTSSpeechBundle' (fat file, but missing compatible architecture
(have 'x86_64,arm64e', need ''))
[loading] Error loading .../SiriTTSSpeechBundle.speechbundle/.../SiriTTSSpeechBundle (same)
[general] Error loading /System/Library/AccessibilityBundles/AXSpeechImplementation.bundle/AXSpeechImplementation (same)
[AXTTSCommon] Error: Unable to speak. No speech service: voice: TTSSpeechVoice ... Name: Samantha ...
             Provider: (null) identifier: com.apple.voice.compact.en-US.Samantha
[audiocomp] AudioComponentPluginMgr.mm:562 reg server remote proxy error ...
             com.apple.audio.AudioComponentRegistrar ... failed at lookup with error 3 - No such process.
```

- 强制 arm64e 后 `missing compatible architecture` 仍 **6 次**；**没有** code-signature/
  "not valid for use in process" 文案，所以这**不是 trustcache 问题**（没有给 TTS 加新 trust）。
- `MacinTalk` 从未加载（stderr 无 MacinTalk），`/System/Library/Speech/Synthesizers` 只有
  `MacinTalk.SpeechSynthesizer` 一个 bundle。
- `Error: Unable to speak. No speech service` + `Provider: (null)` 说明最终没有可用解释器；
  `AudioComponentRegistrar` 是另一个缺失的 macOS audio XPC 服务（当前 iOS 上不存在此服务名）。

## 3. 架构 / 文件确认

- `round59_speech_arch.txt`：`say`、`MauiTTSSpeechBundle`、`SiriTTSSpeechBundle`、
  `AXSpeechImplementation`、MacinTalk 都是 **x86_64 + arm64e** 的 fat binary，各自有 x86_64/
  arm64e 两个 CDHash（具体 hash 在 evidence）。
- `round59_arch_probe.txt`：
  - `uname -m` → `iPad13,5`（chroot 环境 uname 返回机型）；`sysctl hw.cputype=16777228`
    (0x0100000c, ARM64)，`hw.cpusubtype=2`（ARM64E）；`arch` 命令输出 `arm64`。
  - `/usr/bin/arch -arm64e /usr/bin/true` rc0；`-arm64` rc0；`-x86_64` rc1
    `Bad CPU type in executable`（说明 arm64e 切换命令本身有效）。
  - 但 `say` 强制 arm64e 后插件仍被 dyld 以 incompatible arch 拒；说明不只是进程选了
    arm64 slice（也不是普通 trustcache/code-signing）。需进一步比较 plugin 的
    LC_BUILD_VERSION / CPU subtype capabilities 与 iPadOS16 dyld 的支持范围，或找 arm64 版
    的 TTS backend。
- 猜测（未证实）：macOS13 的 arm64e plugin 用了本 iPadOS16 dyld 不接受的 platform/
  subtype/capability；或 chroot 内缺 macOS AudioComponentRegistrar 使 voice service 建立失败。
  `say` 卡住而不是立即报错与后台语音服务等待相符。

## 4. 附带：wrapper 加载态审计

`round59_wrapper_audit.txt`：`/var/jb/usr/macOS/LaunchDaemons` 中很多 macwsguide/系统 wrapper
plist 仍在，但 `launchctl list` 目前只有 `com.macwsguide.macos-opendirectoryd` (13943) 一个
macwsguide LaunchDaemon 处于 loaded（其他如 WindowServer/tccd/trustd 等也不是全部；许多
系统服务以 com.apple.* 显示）。本轮没有 reload 非相关 wrapper，避免造成类似 round57/58 的
崩溃/临时状态；只读调查。

## 5. 当前状态与下一步

- `say` 仍 rc124/hang，AIFF 4096B 无音频；无持久改动、无新 trustcache、无残留 say。
- 下一步建议：
  1. 取 MauiTTSSpeechBundle 的 arm64e slice，读 `LC_BUILD_VERSION` platform/minos/sdk 和
     `LC_CODE_SIGNATURE`/cpusubtype caps；对比一个能被 say 加载的 arm64e 框架是否不同；
     若是 macOS-only platform/CPU subtype 不兼容，记录为 iPadOS dyld 根因而非继续 trust。
  2. 检查 `/System/Library/Frameworks/AudioToolbox.framework/XPCServices` 是否有
     AudioComponentRegistrar，以及能否通过 wrapper/信任让它 check-in；同时看
     TextToSpeech/ AXSpeechManager 查找的 speech service 名字。
  3. 尝试 legacy MacinTalk 路径（`say -v`/环境开关）绕开 TTSPlugins 的 arm64e 失败。
- 证据：`padmac-tcc-fix/evidence/round59_*`，含 `round59_say_arm64e_stderr.txt` 完整 115KB
  stderr、`round59_speech_arch.txt`、`round59_arch_probe.txt`、`round59_run_say_arm64e.txt`、
  `round59_wrapper_audit.txt` 等；脚本在 `scripts/speech/round59_*`。
