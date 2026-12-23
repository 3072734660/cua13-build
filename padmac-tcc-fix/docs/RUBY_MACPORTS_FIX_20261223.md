# Ruby 修复：MacPorts Ruby 3.3（2026-12-23，round 20）

## 原问题与失败的 A/B

- `/usr/bin/ruby` 是 2.6.10 arm64e；`ruby --version` 能运行，但 `require 'stringio'`
  会让 rubygems 加载
  `/System/Library/Frameworks/Ruby.framework/Versions/2.6/usr/lib/ruby/2.6.0/universal-darwin22/stringio.bundle`，
  随后以 `fat file, but missing compatible architecture (have 'x86_64,arm64e', need '')` 失败。
- 解析了 ruby 主程序、stringio.bundle、Perl 等文件：arm64e cpusubtype 均为 `0x80000002`，
  无 subtype 差异。
- **失败的 A/B**：把 `stringio.bundle` 复制到 `/usr/local/lib/ruby-arm64/`，将 arm64e slice 的
  fat 与 Mach-O cpusubtype 改成 arm64（0），用 `sign_installed.sh` 签名并 trustcache。
  结果仍失败，而且报错变为
  `(have 'x86_64,arm64', need '')`。所以单改 cpusubtype 不能解决；
  该副本只是实验（在 `/usr/local/lib/ruby-arm64`，未动系统原文件，可删除）。

## 解决：MacPorts Ruby 3.3（thin arm64）

下载 MacPorts 的 Ventura/arm64 预编译包：

`https://packages.macports.org/ruby33/ruby33-3.3.14_0%2Byjit.darwin_22.arm64.tbz2`

- 大小 18,519,269 bytes；SHA-256
  `e40b4742524577a8c65c10f1586bf9c8ae4a31a20984c03109151eeed0f1bafa`。
- `ruby3.3` 主程序和 `libruby.3.3.dylib` 都是 thin arm64（subtype 0），仅链接
  CoreFoundation、libSystem、libobjc；不使用系统 Ruby.framework。
- 包解压到 rootfs 的 `/opt`（它还有 `+PORTFILE` 等 MacPorts 顶层元数据，和 Perl 包的
  同名文件冲突，所以只解 `./opt`；没有覆盖已有 Perl 文件）。
- 解压后 `/opt/local/bin/ruby3.3` 的 mtime Dec 23 23:40；直接运行已能输出
  `ruby 3.3.14 (2026-11-19 revision f4c37f481b) [arm64-darwin22]`。
- 初次 `require "stringio"` 在 rubygems 加载 `monitor.bundle` 时报
  `code signature invalid`；执行
  `sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh /var/mnt/rootfs/opt/local`
  → `Done. newly-trusted=98 already-trusted=56 skipped(non-Mach-O)=11 no-cdhash=0`。
- 新默认入口（这些路径原不存在）：
  `/usr/local/bin/{ruby,gem,bundle,erb,irb}` → `/opt/local/bin/{ruby3.3,gem3.3,bundle3.3,erb3.3,irb3.3}`。
  原 `/usr/bin/ruby` 保持不变（SHA-256 `a46c96838a4b4b53a22f5e6bf1e73824e63f07bae4842b70637d677c44a22a12`）。

## 验证（默认入口）

```
/usr/local/bin/ruby
ruby 3.3.14 (2026-11-19 revision f4c37f481b) [arm64-darwin22]
$ ruby -e 'require "stringio"; puts StringIO.new("xyz").read'   → xyz
$ ruby -e 'require "json"; puts JSON.generate({ok:true})'      → {"ok":true}
$ gem --version                                                  → 3.5.22
```

`gem`、`bundle`、`erb`、`irb` 都解析到 `/usr/local/bin/*`；boottime 未变
（Dec 10 19:26:53 2026）。上传的 Ruby tarball 已从设备删除。

## 可选扩展的外部 MacPorts 库（round 21 已补齐）

扫描 98 个 `.bundle` 的 LC_LOAD_DYLIB 后，只有 5 个扩展需要 MacPorts 提供的外部库：

- `libffi.8.dylib`（fiddle）
- `libyaml-0.2.dylib`（psych）
- `libz.1.dylib`（zlib）
- `/opt/local/libexec/openssl3/lib/libcrypto.3.dylib`、`libssl.3.dylib`（openssl）

这些库在 round 21 已安装并签名；`require "openssl"/"zlib"/"psych"/"fiddle"` 均通过。
详见 [RUBY_OPTIONAL_EXTS_FIX_20261223.md](RUBY_OPTIONAL_EXTS_FIX_20261223.md)。

## 回滚

```
sudo -n rm /var/mnt/rootfs/usr/local/bin/{ruby,gem,bundle,erb,irb}
```

然后按 `evidence/round34_ruby_tar_list.txt` 中的列表删除本轮 Ruby 安装路径
（**不要**删除整个 `/opt/local`，里面有上一轮的 Perl）。删除后默认 Ruby 回到
`/usr/bin/ruby` 2.6.10（仍无法加载 stringio）。签名时新增的 CDHash 持续到下次重启。

证据：`evidence/round34_*`；脚本：`scripts/ruby/round34_*`。
