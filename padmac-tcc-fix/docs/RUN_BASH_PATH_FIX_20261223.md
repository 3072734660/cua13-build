# run_bash.sh 默认 PATH 修复（2026-12-23，goal round 16）

**结论：** 2026-12-20 记录的 `sudo/git/xcrun/git` 兼容 wrapper 本身还在 `/usr/local/bin`，但
默认 `run_bash.sh -c` 的 PATH 没有 `/usr/local/bin`。因此不额外设 PATH 的调用仍会落到
`/usr/bin/sudo`（PAM 失败）和 `/usr/bin/git`（libxcrun arm64e 加载失败）。把 `/usr/local/bin`
放回 PATH 后，`sudo -n id -u`、`git --version`、`xcrun`、`open -a Calculator` 都恢复。

## 根因

2026-12-23 22:42 (+0800) 从默认入口执行：

```
sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'echo PATH=$PATH'
```

得到 `PATH=/var/jb/usr/bin:/var/jb/usr/sbin:/var/jb/bin:/usr/bin:/usr/sbin:/bin:/sbin`，
没有 `/usr/local/bin`。此时 `command -v sudo git` 分别是 `/usr/bin/sudo`、`/usr/bin/git`：

- `/usr/bin/sudo -n id -u` → rc 1：`sudo_conf_read_v1: clearing SUDO_CONF_PLUGINS ...`
  `unable to initialize PAM: State not recoverable`
- `/usr/bin/git --version` → rc 1：`xcrun: error: unable to load libxcrun ... missing compatible architecture ...`

而 `/usr/local/bin/sudo`（already-root wrapper）、`/usr/local/bin/git` 链接和
`/usr/local/bin/open`（macws_control_probe launch-path wrapper）都存在，只是没进默认 PATH。
12-20 的 `round13_final_recheck.txt` 里能看到 `which open` 返回 `/usr/local/bin/open`，说明那次
验证使用的 PATH 与默认 `run_bash.sh -c` 不同；所以“已修”的 wrapper 对普通调用并不可见。

## 修复与备份

只在一处加了 PATH（保留原有 locale / HOME 逻辑）：

```
# run_bash.sh: 补回 chroot 的 /usr/local/bin（仅当尚未包含）
path=${PATH:-/usr/bin:/bin:/usr/sbin:/sbin}
case ":$path:" in
    *:/usr/local/bin:*) ;;
    *) path=/usr/local/bin:$path ;;
esac
export PATH="$path"
```

设备路径：`/var/jb/usr/macOS/bin/run_bash.sh`

| 文件 | SHA-256 |
| --- | --- |
| 修改前 / 备份 `run_bash.sh.pre-pathfix-20261223` | `0642f0dcbe1ddf3cf26007d3710192688655f05ac9a1420db813d33497eac59e` |
| 修改后 `run_bash.sh` | `2bdca5d7793267f0b041fa1bc8088d66031fd1e0c57c3fa4bba63fe2cc0b4cc1` |

备份是 `cp -p` 的同目录 `run_bash.sh.pre-pathfix-20261223`。临时上传件在宿主
`/var/mobile/run_bash.round30.sh`（权限 644），已从宿主原样复制为 root:wheel 755 后生效。

## 已验证（默认入口，无需手动 PATH）

- `PATH` 变为 `/usr/local/bin:/var/jb/usr/bin:...`；
  `command -v sudo git open xcrun clang python3` 中除 xcrun 外均为 `/usr/local/bin/*`。
- `sudo -n id -u` → `0`（rc 0）；`git --version` → `git version 2.39.2 (Apple Git-143)`（rc 0）；
  `xcrun --find clang` → CLT clang（rc 0）；`xcrun --show-sdk-path` → MacOSX.sdk（rc 0）。
- `python3 --version` → 3.13.12；`clang --version` → Apple clang 14.0.3；`locale charmap` → UTF-8；
  `HOME=/private/var/root`，`LANG=LC_ALL=en_US.UTF-8`。
- `osascript -e 'return 1+1'` → `2`（rc 0）；Finder 脚本 → `Finder`（rc 0）；`dscacheutil -q host localhost` → rc 0。
- `open -a Calculator` → open_rc=0，随后出现 PID 30511
  `/System/Applications/Calculator.app/Contents/MacOS/Calculator`；验证后 TERM，进程消失。
- `sysctl -n kern.boottime` 前后相同（Dec 10 19:26:53 2026），没有重启/respring；WindowServer (18650)、
  Finder (18892)、Dock (18958) 等 PID 未变。

证据记录（本轮临时目录 `F:\wjh的玩具\越狱\ipadpro\compatfix_20261220` 以及本仓库 evidence）：

- `round30_compat_probe.txt`：修复前的完整只读复测（sudo rc1、git rc1）。
- `round30_compat_probe_after_pathfix.txt`：修复后的同一套复测（sudo rc0、git rc0）。
- `round30_after_pathfix_verify.txt`：PATH/which/boottime 的修复后读回。
- `round30_pathfix_test.txt`：手动 PATH 的对照测试。
- `round30_open_calculator_test.txt` / `round30_close_calculator.txt`。

## 本探针仍未解决（修复 PATH 不改变）

`perl -v` rc134（libperl.dylib arm64e）；`ruby --version` 正常但 `require 'stringio'` rc1；
`osascript → System Events` 仍 -10810 / 启动后 -600；`mdutil -s /` → Spotlight server is disabled；
`diskutil list` rc1；`networksetup -getinfo Wi-Fi` rc4；`dscl . -list /Users` rc70；
`system_profiler SPSoftwareDataType` 无输出；`say` 20s 超时 rc124。`security default-keychain`
能读，Keychain 写入本轮未复测；`hdiutil info` 能输出框架版本但 create 未测。以上尚未关闭。

## 回滚

```
sudo -n cp -p /var/jb/usr/macOS/bin/run_bash.sh.pre-pathfix-20261223 \
             /var/jb/usr/macOS/bin/run_bash.sh
```

回滚后 SHA-256 应回到 `0642f0dc...`；再验证 `run_bash.sh -c 'echo $PATH'` 不包含
`/usr/local/bin`，以及 `sudo -n id -u` 恢复 rc1（即回到修复前）。
