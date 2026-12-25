# Spotlight round 70：手动创建空前 /.Spotlight-V100 仍无法让 mdutil 识别卷（2026-12-25）

**仍 no index。** round63 之后 mds/mds_stores 已稳定，`mdutil -s /` 从 disabled 变为
`Error: unknown indexing state.`。本轮试一个可逆假设：是否因为缺 `/ .Spotlight-V100`
目录导致状态 unknown；手动创建空目录后再 `mdutil -i on /`。

## 结果

- 操作前 `/var/mnt/rootfs/.Spotlight-V100` 不存在。
- `mkdir -p /var/mnt/rootfs/.Spotlight-V100; chown root:wheel; chmod 700` 成功，
  空目录（`ls -la` 只有 . 和 ..）。
- `mdutil -s /` 仍 `Error: unknown indexing state.`；
  `mdutil -i on /` 仍 `Error: unable to perform operation. (-400)` + unknown indexing state。
  无新文件写入该目录（仍 empty）。
- 结论：不是缺索引目录；是 mds 的卷识别/状态（可能来自 chroot 卷布局 `/System/Volumes/Data -> ../..`
  或 mds volume manager 没有该卷记录）导致 unknown，mds 不创建 store。
- 已 `rmdir /var/mnt/rootfs/.Spotlight-V100` rc0，确认路径不存在；无持久改动。
- mds/diskarb/mds_stores/opendirectoryd 仍四个 running（PID 23723/23655/23743/23418）。

## 证据

`padmac-tcc-fix/evidence/round70_mdutil_try_mkdir_store.txt`、
`round70_cleanup_mkdir.txt`；脚本 `scripts/spotlight/round70_*`。
