# iPad Files ⇄ macOS Desktop 映射修复（padmac，2026-12-23）

## 为什么之前“不是所有桌面文件夹都映射到了 iPad”

1. `~/Desktop` 下有 6 个顶层目录：`3d`、`deepseek`、`llm`、`llm-tools`、`stellaros`、`stellaros-tools`。
2. iPad Files 的 LocalStorage（FileProvider）**不能枚举 bindfs 挂载点**：
   `macPad/桌面`、`文稿`、`下载` 虽然 `mount` 里存在于磁盘，但
   `/usr/bin/fileproviderctl enumerate ... --item fid=1907080` 根本看不到它们。
   这是 12-19 报告里记录过的问题。
3. 之前为了让 Files App 能看到，给 `deepseek`、`stellaros`、`stellaros-tools`
   在根下做了**硬链接镜像**（同 inode；目录另建）。后来 Desktop 又多了
   `3d`、`llm`、`llm-tools`，没有补镜像 → 所以 iPad 上只看到 3 个桌面文件夹。
4. 根目录原来 `root:wheel 755`，Files App 也无法在 padmac 根下新建文件夹。

证据：
- `fileproviderctl enumerate com.apple.FileProvider.LocalStorage --item fid=1907080`
  改前只列 `deepseek`, `stellaros`, `stellaros-tools`, `放入 macOS`
- 改后列 `3d`, `deepseek`, `llm`, `llm-tools`, `stellaros`, `stellaros-tools`, `放入 macOS`

## 已做的修改

原脚本备份：`/var/jb/usr/macOS/bin/macws_shared_folders.sh.pre-padmac-20261223`
（设备上原文件 16995 字节；新版由 `ipadpro/cua13_20261222/build_padmac_script.py` 生成）

1. **改名 macPad → padmac**：脚本里所有 `$FPS/macPad` → `$FPS/padmac`；
   磁盘目录 `File Provider Storage/macPad` → `.../padmac`（同一 FileProvider item
   `fid=1907080`，名字立即变成 padmac）。`com.macpad.shared-inbox.plist` 的
   WatchPath 自动跟随为 `.../padmac/放入 macOS`。
   （`/Users/Shared/macPad` 等其他内部路径没改，它们不是 Files 目录。）

2. **`sync_desktop_mirrors()`**：对 `~/Desktop/*` 的每个顶层目录在 padmac 根
   做 `cp -al` 硬链接镜像；同名源消失时删除 stale 镜像。
   - 文件共享 inode（不复制数据）
   - 改 `~/Desktop` 的新增/改名会改变源目录 stat：gating 自动触发该 sync。
   - 不再每次 share 都全量重建（之前会把 ~11万条重做 10 分钟）。
     state 签名在 `/var/jb/var/mobile/.macpad-desktop-mirror-state`；
     state 一致就跳过；每 6 小时强制全量一次；`MACPAD_FORCE_DESKTOP_MIRROR_SYNC=1` 可强制。
   - WatchPaths 增加 `/private/var/mnt/rootfs/private/var/root/Desktop` 和
     `$FPS/padmac`（后者用于反向新建）。

3. **反向入口 `adopt_ipad_created_items()`**：
   - 根目录改 `root:mobile 1775`（sticky）：mobile(Files) 可在根新建文件夹，
     但不能重命名/删除 root 拥有的受管映射/镜像。
   - Files 在 padmac 根新建一个文件夹（例如 `放入macos`）→ 触发 share →
     搬到 macOS `~/Desktop/同名` → 立刻 `cp -al` 回 padmac 同名镜像 →
     FileProvider 枚举看到它。
   - 如果 Desktop 已有同名，自动后缀 ` (2)` 等，不覆盖。
   - 只处理目录（不是文件）。
   - `status` 把 6 个目录报告为 `desktop-mirror (hardlink snapshot)`（不是 local-only）。

## 验证

- `status` rc=0：3 个 mapped（桌面/文稿/下载 mount）+ 6 个 desktop-mirror。
- `fileproviderctl` 改后：padmac 下是 6 个桌面文件夹 + 放入 macOS。
- 反向测试（21:59:32）：以 mobile 身份在 padmac 根 `mkdir reverse-test-20261223`
  → WatchPath 自动触发 → 日志 `adopted iPad-created folder to Desktop: reverse-test-20261223`
  → Desktop 出现同名目录 + FileProvider 枚举出现（fid5838703）。
  测试后已清理两边、恢复 state 签名（2450566411 232）。
- Job 空闲时 `launchctl list` 第一列是 `-`；reload 后快速变回 idle，无新的
  `desktop mirror synced` 日志（gating 生效），没有重跑 10 分钟重建。

## 仍未改变

- 原有 `放入 macOS` 收件箱仍按原设计把里面的文件移到 `~/Downloads`（不是 Desktop）。
  这次新增的是：在 padmac 根**新建任意文件夹**（包括名字叫 放入macos 的）→ 自动到
  macOS Desktop。
- 硬链接镜像是目录树快照：在 macOS 里原地修改文件内容（同 inode）会即时反映；
  在子目录更深处新建文件要等下一次同步（6 小时内）才会出现在 iPad 上。
