# Ruby 可选扩展依赖补齐（2026-12-23，round 21）

第 20 轮默认 Ruby 3.3.14 已可用，但 `require "openssl"` 等可选扩展仍缺 MacPorts 库。
扫描 98 个 `.bundle` 的 LC_LOAD_DYLIB 后，只有 5 个扩展引用 `/opt/local` 下的外部库：

- `libffi.8.dylib`（fiddle）
- `libyaml-0.2.dylib`（psych）
- `libz.1.dylib`（zlib）
- `/opt/local/libexec/openssl3/lib/libcrypto.3.dylib`、`libssl.3.dylib`（openssl）

## 安装的 MacPorts 包

全部来自 `https://packages.macports.org/<name>/`，darwin_22.arm64：

| 文件 | 大小 | SHA-256 |
| --- | ---: | --- |
| zlib-1.4_0.darwin_22.arm64.tbz2 | 192,059 | `eaef5812a5167fc9e0bc0e83f439fd6832ff1a8aa9db9d6da6351ae227f07126` |
| libyaml-0.2.5_0.darwin_22.arm64.tbz2 | 80,299 | `7f0d2597551ab1d90c5d4b206e218c86b393dfa0abd165c8ac7deb4dc43d7ad2` |
| libffi-3.6.0_0.darwin_22.arm64.tbz2 | 35,962 | `50eb798c71d052a5255448e6b606cb4569c0edf003ceb5f237c988ad797a3ef7` |
| openssl3-3.6.5_1.darwin_22.arm64.tbz2 | 9,414,288 | `1343b0e33776f64e9fb733aa5ced853651afe82e200da264c1f0c9dd81c95607` |

第 20 轮已经验证 Node `fetch` 可读 MacPorts 目录（curl/PowerShell 在该站会 501），
本轮用 Node fetch 下载，目录列表由
[`round35_macports_list.mjs`](../scripts/ruby/round35_macports_list.mjs) 筛选。`gdbm` 是 Ruby
Portfile 的 build depend，但没有 `.bundle` 引用它，本轮未安装。

## 安装与验证

- 4 个库在 `/opt/local` 下原本都不存在；`./opt` 路径冲突检查 0；只解 `./opt`，不触碰已有 Perl/Ruby。
- 安装后：`/opt/local/lib/{libz.1.dylib,libyaml-0.2.dylib,libffi.8.dylib}`、
  `/opt/local/libexec/openssl3/lib/{libcrypto.3.dylib,libssl.3.dylib}`。
- 再次执行 `sign_installed.sh /var/mnt/rootfs/opt/local`：
  `Done. newly-trusted=10 already-trusted=154 skipped(non-Mach-O)=11 no-cdhash=0`。
- 默认 `ruby`（3.3.14）验证：

  ```
  require "openssl"; require "zlib"; require "psych"; require "fiddle"
  → all_ok
  OpenSSL 3.6.5 29 Sep 2026 / Zlib 3.1.2 / Psych 5.1.2 / Fiddle 1.1.2
  ```

- boottime 未变（Dec 10 19:26:53 2026）；上传的 4 个 tarball 已从设备删除。

证据：`evidence/round35_*`；脚本：`scripts/ruby/round35_*`。
