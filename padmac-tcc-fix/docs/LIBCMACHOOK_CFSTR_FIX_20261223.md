# libmachook CFSTR/CFEqual PAC trap 修复（round 25，2026-12-23 EST / 12-24 00:xx CST）

## 根因

前几轮把 `diskmanagementd` 与 `networksetup -listallhardwareports` 的 SIGTRAP 定位到
`CFEqual` 中的 pointer authentication trap。本轮从 dyld shared cache 抽出
CoreFoundation 的 __TEXT（5,087,232 bytes，与 crash 的 usedImages size 一致）并反汇编：

- crash pc 是 `CFEqual+0x2FC` 的 `brk #0xc472`，紧跟在
  `autda x16,x17 → xpacd x17 → cmp → b.eq` 的认证失败分支后。
- 被验证的 `x19` 是 libmachook 里 `CFSTR("IOMatchCategory")` 的常量对象
  （crash 时 x19=x1=0x1032288a0；libmachook base=0x10313c000，偏差 0xec8a0）。
  从该对象读出的 `x11`（isa 指针）= 0x1e05305d8；`autda` 失败后 x16 变成
  `0x200001e05305d8`，`xpacd` 恢复为 0x1e05305d8，比较不等 → brk。
- 调用点：`MacWSIORegistryEntrySearchCFProperty` 在 0x6a470 `bl 0xb5830`；
  该 stub 是 `ldr x16,[GOT 0xe80a8]; braa x16,x17`。因此不是普通参数问题，
  而是这个 CFSTR 对象的 isa PAC 在本运行环境下过不了 CoreFoundation 的 autda。

## 修复（padmac commit 23327c6）

只改 `libmachook/Compatibility/MacWSIOKitRegistry.m`（19 insertions / 4 deletions）：

- 新增 `MacWSCFStringEqualsASCII()`：使用 `CFStringGetCString()` + `strcmp`
  比较 `"IOMatchCategory"` / `"IOAcceleratorES"`，不再对这几个 CFSTR 调用 `CFEqual`。
- 替换返回值 `CFSTR("IOAccelerator")` 为
  `CFStringCreateWithCString(kCFAllocatorDefault, "IOAccelerator", kCFStringEncodingUTF8)`
  （在释放 value 前创建，失败则返回 value），避免再次使用该 CFSTR isa。
- 语义不变：只有 key=IOMatchCategory 且 value=IOAcceleratorES 时才翻译为 IOAccelerator。

设备端源码（`/var/jb/var/mobile/macPad/libmachook/Compatibility/MacWSIOKitRegistry.m`）
原文件 hash `a8d8161b…` 备份为 `.pre-cfeq-20261224`，上传后源码 hash
`8d936932…`。旧 libmachook 备份在
`/var/jb/var/mobile/cfeq_fix_backup_20261224/`（host/rootfs 的 arm64e+arm64 共 4 个）。

用设备上的 `bash misc/build_on_ios.sh --fast-force` 重建（需先 export
`THEOS=/var/jb/var/mobile/theos`；第一次未设置被 guard 升 full 并在 make 前失败，
没有部署）。构建结果：

| slice | 修复前 SHA-256 | 修复后 SHA-256 |
| --- | --- | --- |
| arm64e | `114537b50efb58fa1d7aef6c61469c3921be310b80b68097cdc59db501386cc3` | `8c5eaf005c652bb84a030c22e8018f4ac41f70adffd6a9ad8a557050b97cb249` |
| arm64 | `0bc8383f343915b60a0fd1dbde23340be2d466ab19de038eb05c9ffbbf447554` | `adc3a4433c57afd88ce27de8970458f4a6c1432c721eea3c9120648ea996d0b7` |

host `/var/jb/usr/macOS/lib/` 与 rootfs `/usr/local/lib/` 两处新 hash 一致。
boottime 未变（Dec 10 19:26:53 2026）；未重启/respring。

## 修复后验证

- `run_bash.sh -c 'echo hi; osascript -e "return 1+1"'` → `hi`、`2`，rc0。
- `networksetup -listallhardwareports` → rc0，列出 Ethernet en2/en3、Wi-Fi en0、
  Thunderbolt 1 等（之前同一命令 SIGTRAP）。
- 原来的 `networksetup -detectnewhardware` 在 60s 外层 timeout 时仍未退出，但之后完成
  并写出了完整的 preferences 配置（`listallnetworkservices` 现在列出
  `Ethernet Adapter (en2)`、`Ethernet Adapter (en3)`、`Thunderbolt Bridge`、`Wi-Fi`；
  `networksetup -getinfo "Wi-Fi"` rc0，显示 DHCP Configuration、IPv6 Automatic、
  link-local address、Wi-Fi ID）。
- `diskutil list` / `diskutil info disk0` rc0（info 返回真实设备名与卷信息）；
  连续 3 次 info 均 rc0，没有新的 diskmanagementd crash 报告（最后一份仍是
  2026-12-24 00:18:36，改后无新增）。
- `hdiutil create -size 5m -fs HFS+` **仍**失败：`设备未配置`（rc1），未生成文件；
  这是 disk image IO 侧的剩余问题，不随本次 CFEqual 修复消失。
- 普通 app：`open -a Calculator` rc0，成功出现 PID 66904，测试后已 TERM；
  SpringBoard 仍存活。WindowServer PID 18650 / Dock 18958 原 PID 在。

## 说明

`networksetup -detectnewhardware` 命令本身仍会超过 60s。超时后其 chroot 子进程会变成
orphan（之前实测 PID 65953），并在稍后完成配置；所以本轮结论是 **service/list/getinfo
与磁盘 info 已恢复，detect 流程仍然慢**，不把它记作完整 network 验收。

## 回滚

旧 libmachook 仍在 `/var/jb/var/mobile/cfeq_fix_backup_20261224/`。回滚时用
`rm -f` + `cp` 将 host/rootfs 的 arm64e 与 arm64 文件换回旧件（避免复用 inode），
再按原信任方式确保旧 CDHash 在 trustcache。源码备份
`MacWSIOKitRegistry.m.pre-cfeq-20261224` 也仍在设备上。

证据：`evidence/round39_*`（含 `round39_disasm_cfequal.txt`、构建日志、after 测试与
final verify）、`scripts/libmachook/round39_*`、`round39_fix.diff`。
