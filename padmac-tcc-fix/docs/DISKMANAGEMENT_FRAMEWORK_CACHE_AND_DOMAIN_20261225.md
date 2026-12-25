# diskutil round 66：domain 警告非差异；DiskManagement.framework 磁盘文件 open 失败/疑在 dyld cache（2026-12-25）

**仍未修好 diskutil。** round65 留下两个待验证点：round64 的 `launchctl print` 提示
“Please switch to user/foreground/...”，以及 DiskManagement framework 的客户端服务名。
本轮核对后：前一个不是 diskmanagement 独有（opendirectoryd 也在 user/501）；后者在磁盘
上无法读到 framework 二进制（symlink open FileNotFoundError）。

## 1. installed wrapper plist 正确

`round66_dm_plist_domain_check.txt` 直接 cat 设备上
`/var/jb/usr/macOS/LaunchDaemons/com.macwsguide.diskmanagementd.plist`：

- Label `com.macwsguide.macos-diskmanagementd`（自定义）
- ProgramArguments `launchdchrootexec 0 0 /var/mnt/rootfs /usr/libexec/diskmanagementd`
- MachServices dict 的 key **`com.apple.diskmanagementd` → true**
- KeepAlive/RunAtLoad true（round65 恢复原 plist 后，未 loaded；当前 launchctl 无 diskmanagementd）

没有拼写错误，也没有被旧版本覆盖。

## 2. domain 警告不是差异

`launchctl print system/com.macwsguide.macos-opendirectoryd` 也给出相同警告，然后显示：

```
Warning: Please switch to user/foreground/com.macwsguide.macos-opendirectoryd service identifier
user/501/com.macwsguide.macos-opendirectoryd = {
    active count = 7
    state = running
    ...
}
```

即 **正在工作、dscl 可访问的 opendirectoryd 同样在 user/501 domain**，`launchctl print
system/...` 只是把目标域提示出来。因此 round64 对 diskmanagementd 的
“user/foreground” 警告不是它与 opendirectoryd 的关键差异；两者都以 root `launchctl load`
进入同一 user/501 domain。之前用错 domain 的猜测被排除。

## 3. DiskManagement.framework 磁盘路径无法读取（dyld cache 可能）

`round66_find_dm_framework.txt`：实际 framework 目录存在
`/var/mnt/rootfs/System/Library/PrivateFrameworks/DiskManagement.framework`，
`round66_dm_framework_ls.txt` 显示其中 `DiskManagement -> Versions/Current/DiskManagement`。
但是 chroot 内 Python `open('/System/Library/PrivateFrameworks/DiskManagement.framework/DiskManagement','rb')`
抛 `FileNotFoundError`（`round66_dm_framework_strings.txt`），尽管 host `find` 列出了入口。
说明该 framework 的实体可能是 macOS dyld shared cache 提供（磁盘上 stub/symlink 不完整），
所以无法像 diskmanagementd 那样直接从磁盘文件扫描客户端服务名字符串。
- `round65_dm_service_strings.py` 上次对实际 framework 路径的读取也失败；只有
  `/usr/libexec/diskmanagementd` 的字符串被成功扫描。
- 这解释了 client 错误里的 `[framework]` 来自 dyld cache 中的 DiskManagement 代码，而
  不是 readlink 的磁盘二进制。要拿客户端服务名需要从 dyld_shared_cache 提取或查 SDK/
  dyld cache，不再是小路径工作。
- 本轮没有做 dyld cache 提取。

## 4. 当前状态

- 未 reload diskmanagementd，保持 round65 结束状态：diskarb 20285、mds 20596、
  mds_stores 20636、opendirectoryd 13943 仍 loaded；无 diskmanagementd process。
- 无新 trustcache、无系统文件/原 plist 修改。
- 下一步可考虑从 `dyld_shared_cache_arm64e` 抽 DiskManagement.framework 或用 Mac SDK 的
  DiskManagement 头文件/二进制找 client 的 XPC service 字符串；或者测试 `diskutil` 与
  diskmanagementd 的 bootstrap_look_up 返回值，确认 Server not available 对应
  BOOTSTRAP_SERVICE_NOT_FOUND / 不同 namespace。

## 5. 证据

`padmac-tcc-fix/evidence/round66_dm_plist_domain_check.txt`、`round66_find_dm_framework.txt`、
`round66_dm_framework_strings.txt`、`round66_dm_framework_ls.txt`；脚本在
`scripts/diskutil/round66_*`。
