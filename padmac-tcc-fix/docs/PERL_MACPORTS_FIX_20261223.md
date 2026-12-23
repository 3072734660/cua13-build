# Perl 修复：MacPorts Perl 5.34（2026-12-23，round 19）

## 原问题

- `/usr/bin/perl`（5.30）启动即失败：
  `Library not loaded: /System/Library/Perl/5.34/.../libperl.dylib ... missing compatible architecture
  (have 'x86_64,arm64e', need '')`（实际路径按 5.30/5.34 各自版本）。
- 机器上同时有 `/usr/bin/perl5.30` 和 `/usr/bin/perl5.34`，两者都是
  x86_64+arm64e，libperl 同样为 x86_64+arm64e。升级/改版本无效。
- 解析了 6 个相关文件（perl 5.30/5.34、ruby、libperl 5.30/5.34、ruby stringio）：
  FAT header 和 Mach-O header 的 arm64e cpusubtype 都是 `0x80000002`，**不存在 subtype
  不一致**。`/usr/bin/otool`、`/usr/bin/lipo` 也因 xcrun/libxcrun 的同一 arm64e 错误不能工作，
  所以 cpusubtype 是下载后用 Python 直接读 header 得到的。
- `/opt/local` 之前不存在（rootfs 的 `/opt` 是空目录）；没有可用的 MacPorts/Homebrew
  Perl/Ruby 替代。

## 解决：独立的 thin arm64 Perl

下载并校对了 MacPorts 的 Ventura/arm64 预编译包：

`https://packages.macports.org/perl5.34/perl5.34-5.34.3_1.darwin_22.arm64.tbz2`

- 大小 16,890,327 bytes；SHA-256
  `376c69b03237468ce79e02c73991020cad0f753f3b657663182e1f429210805f`
- `perl5.34` 是 **thin arm64**（cpusubtype 0），只链接
  `/opt/local/lib/perl5/5.34/darwin-thread-multi-2level/CORE/libperl.dylib` 和
  `/usr/lib/libSystem.B.dylib`，完全不走系统的 arm64e Perl/libperl。
- `sudo -n tar -xpf <包> -C /var/mnt/rootfs` 解压（/opt/local 是新目录）；
  然后 `sudo -n ln -s /opt/local/bin/perl5.34 /var/mnt/rootfs/usr/local/bin/perl`。
  默认 `run_bash.sh` PATH 的 `/usr/local/bin` 排在 `/usr/bin` 前，因此 `perl` 直接指向新版本。
  原 `/usr/bin/perl` 未改动（SHA-256 `a9a164c25f5ce583d2e6da0007be02f9a2444fc40035a700c0fe6b508e52a537`）。
- `perl5.34` 初次运行时 `JSON::PP` 加载 `B.bundle` 被 AMFI 报 `code signature invalid`。
  按项目流程执行
  `sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh /var/mnt/rootfs/opt/local`：
  `Done. newly-trusted=52 already-trusted=2 skipped(non-Mach-O)=0 no-cdhash=0`。
  （日志：`evidence/round33_sign_perl.log`。）

## 验证（默认入口）

```
$ command -v perl
/usr/local/bin/perl
$ perl -e 'print $^V'
v5.34.3
$ perl -e 'print 1+1'
2
$ perl -MJSON::PP -e '...' → {"ok":1}
$ perl -MDigest::SHA -MPOSIX -e 'print "modules-ok\n"' → modules-ok
$ perl -e 'use B; print "B-ok\n"' → B-ok
```

`path=/opt/local/bin/perl5.34 version=v5.34.3`；`perl -v` rc 0；boottime 未变。
安装后可用文件哈希：

- `/opt/local/bin/perl5.34`: `4be31121c47919d9ba6672bcf9d5472140b7ec2bf3c73dc2199bef3aa1a2c0fc`
- `/opt/local/lib/perl5/5.34/darwin-thread-multi-2level/CORE/libperl.dylib`:
  `2d9014f49c51082dcbb33a4752cd02dce663c31c7cac577000dd728279b267ab`

## 回滚

```
sudo -n rm /var/mnt/rootfs/usr/local/bin/perl
sudo -n rm -rf /var/mnt/rootfs/opt/local
```

两个路径都是本轮创建的；回滚后 `perl` 回到 `/usr/bin/perl`（仍会报原错误）。签名时新
加入 trustcache 的 52 个 CDHash 不能在本次 boot 中撤销，重启后自然消失。
上传的 `/var/mobile/perl5.34-5.34.3_1.darwin_22.arm64.tbz2` 临时安装包已删除。

## 仍未解决

Ruby 2.6.10 主程序仍能跑，但 `require 'stringio'`/gems 的 stringio.bundle 仍失败
（与 Perl 原问题形式相同）；本轮未处理。其它遗留项（Keychain 写入、networksetup、
dscl、say、hdiutil、system_profiler 等）状态未变。

证据：`evidence/round33_*`，脚本：`scripts/perl/round33_*.sh`。
