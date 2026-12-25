# Keychain round 61：默认 login keychain 存在；新建 keychain/设置 search list/加 -A 仍失败（2026-12-25）

**仍未修好 Keychain。** 本轮测试了之前未试过的“绕开默认 login keychain”路线：
`security create-keychain -p ...` 新建专用 keychain、`-A` + 显式 keychain 位置参数、
`security list-keychains -s`/`default-keychain -s` 初始化 search list。全部失败；没有新增
持久文件或 keychain 条目。

## 1. 环境确认

`round61_keychain_env.txt`：

- `HOME=/private/var/root`，uid=0。
- `security default-keychain` → `"/Users/root/Library/Keychains/login.keychain-db"`；
  该文件**存在**（20,460 B，根目录 `/Users/root/Library/Keychains` 存在）。
  `/var/root/Library/Keychains` 也存在（只有 UUID 子目录，无 login 文件）。
- `security list-keychains` → `SecKeychainCopySearchList: One or more parameters passed to
  a function were not valid.`（不是简单的“search list 为空”）。
- `security show-keychain-info ...` 也 SecKeychainCopySettings invalid。

## 2. 新建专用 keychain（失败）

脚本 `round61_keychain_try_create.sh` / `round61_keychain_env.sh`：

```
security create-keychain -p r61pass /private/tmp/r61_test.keychain-db
  → SecKeychainCreate /private/tmp/r61_test.keychain-db: One or more parameters passed to a
    function were not valid.
  → rc=206，文件未创建（ls No such file）
```

尝试路径 `/private/tmp`、`/private/tmp/...keychain`（无 -db）、
`/var/root/Library/Keychains/...` 均相同 rc206。

`security unlock-keychain -p r61pass <new>`、`show-keychain-info`、`delete-keychain` 也均
SecKeychain* invalid（因为文件不存在/同一 API 失败）。所以无法得到一个私有的
password-protected keychain 来 add/find。`security` 的 CLI 参数 `-k` 不是合法选项
（keychain 是位置参数）；本轮失败并非 -k 造成（create 本身已失败）。

## 3. 显式 keychain / -A（仍授权失败）

`round61_keychain_try_A.sh`：

```
security add-generic-password -A -s cua13.r61.test -a cua13-r61 -w r61-temp-pass \
   /Users/root/Library/Keychains/login.keychain-db
→ SecKeychainItemCreateFromContent (/Users/root/Library/Keychains/login.keychain-db):
  Unable to obtain authorization for this operation.
→ ADD_A_RC=152
security find-generic-password ... → rc44 (The specified item could not be found)
security delete-generic-password ... → rc44
```

`-A`（Allow any application access）只影响 item ACL，不改变创建授权；显式 keychain 路径
与默认路径结果一样都是 -60008 对应 rc152。

## 4. 尝试修复 search list（失败）

`round61_keychain_list_fix.sh`：

```
security list-keychains -s /Users/root/Library/Keychains/login.keychain-db
→ SecKeychainSetSearchList: One or more parameters passed to a function were not valid.
security default-keychain -s ... → SecKeychainSetDefault: ... not valid.
之后 list-keychains 仍 invalid；create-keychain 仍 rc206；add -A 仍 rc152。
```

## 5. 结论/当前状态

- 默认 keychain 文件存在，不是“缺文件”；新建 keychain/设置 search list/显式路径/-A 均
  无法绕开授权失败（SecKeychainCreate/CopySearchList/SetSearchList 返回 errSecParam 类
  invalid，add 到 login keychain 返回 -60008 授权）。
- 与 round52/53/58 结论一致：在没有 Aqua/session 的 root chroot 上下文，Security 的
  keychain 创建/写入授权不可用；在找到注入 GUI security session 的办法前，Keychain
  写入仍不可修（读 Find 也因无条目 rc44）。
- 本轮未新建成功任何 keychain，无残留 test 文件（脚本 rm）；未修改 API 或系统文件。
- dscl/opendirectoryd 未受影响。
- 证据：`padmac-tcc-fix/evidence/round61_keychain_*.txt`；脚本在
  `scripts/keychain/round61_keychain_*`.
