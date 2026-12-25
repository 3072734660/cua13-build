# say round 62：AudioComponentRegistrar agent 版 + 原 label 仍无改善，已回滚（2026-12-25）

**仍未修好 say。** round60 用自定义 label + daemon `-daemon` wrapper 运行
AudioComponentRegistrar，但 `say` 仍 lookup No such process；本轮改试 macOS 的 **agent 版本**
（无 `-daemon`、MachServices 加 `com.apple.audio.AudioComponentPrefs`）并且用 **原 label**
`com.apple.audio.AudioComponentRegistrar`，看能否正常 check-in。

## 结果

- 用原 label + agent ProgramArguments (`launchdchrootexec 0 0 /var/mnt/rootfs
  /System/Library/Frameworks/AudioToolbox.framework/AudioComponentRegistrar`，无 -daemon，
  MachServices: main + Prefs) 建临时 wrapper，load rc0。
- `launchctl list`: **19663 0 com.apple.audio.AudioComponentRegistrar**；
  `ps`: PID19663 `/System/.../AudioComponentRegistrar`。
- `launchctl print system/com.apple.audio.AudioComponentRegistrar` 显示 state=running、pid=19663、
  active count=1、last exit none，但 **未显示 Mach service 被客户端发现**。
- 重跑 Fred/Albert（`round62_load_audio_registrar_agent.txt`）：
  - 输出仍 4096B AIFF，missing compatible architecture 20；no_service 0；
  - `round62_say_Fred_after_agent_stderr.txt`：`AudioComponentRegistrar ... No such process` **2 次**，
    `TTSAQ: failed to start with err -50` **3 次**，与 round60 完全相同（stderr 长度同为 84950 B）。
- 结论：即便原 label + agent 参数 + 两个 MachServices，AppleComponentRegistrar 作为独立进程
  能跑，却仍旧无法被 say 所在 bootstrap 查到（猜测 launchdchrootexec/chroot MachServices
  只对部分进程生效，或 AudioComponentRegistrar 不执行 check-in）。此路线无改善。
- 已 unload 并删除 `/var/jb/usr/macOS/LaunchDaemons/com.apple.audio.AudioComponentRegistrar.plist`；
  当前无 AudioComponentRegistrar 进程；`dscl . -list /Users` 仍 117 行，
  opendirectoryd PID13943 未受影响。无新增 trustcache（两个 hash 是 round60 已加，当前 boot
  仍残留）。无系统文件/原 plist 修改。

## 证据

`padmac-tcc-fix/evidence/round62_load_audio_registrar_agent.txt`、
`round62_say_Fred_after_agent_stderr.txt`、`round62_unload_audio_registrar_agent.txt`；
plist/脚本在 `scripts/speech/round62_*`。
