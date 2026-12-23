# CFEqual PAC trap 的指令级取证（2026-12-23，round 23）

## 更正上一轮的一处误述

`networksetup-2026-12-24-000038.ips` 与 `diskmanagementd-2026-12-23-225340.ips` 的
第一帧都是 `CFEqual`，`imageOffset=0xA9E0`，但 **`symbolLocation=764 (0x2FC)`**。
所以实际 fault 是 `CFEqual + 0x2FC`，不是 CFEqual 的入口（上轮文档写“入口”，已更正）。
另外，栈里 `MacWSIORegistryEntrySearchCFProperty` 的 `imageOffset=0x6A474` 是返回地址，
不是出错指令地址。

两个崩溃的 pc 都在 `0x1855819e0`（CoreFoundation base + 0xA9E0），ESR 描述均为
`(Breakpoint) pointer authentication trap DA`；两个崩溃的 `x1` 都指向 libmachook 内的
同一 CFString（内容为 `IOMatchCategory`）。但 fault-time 寄存器可能已被 CFEqual 改写，
不能仅凭这一点断言 CFEqual 参数有误。

## libmachook 的 CFEqual 调用点

本地使用 capstone 反汇编了设备当前 `libmachook.dylib`
（本地文件 `round32_libmachook_device.dylib`，SHA-256
`114537b50efb58fa1d7aef6c61469c3921be310b80b68097cdc59db501386cc3`）。

符号 `MacWSIORegistryEntrySearchCFProperty` 的起点（imageOffset 0x6A404）有一段标准
arm64e 函数序言（`pacibsp; sub sp…`）。在类型检查之后：

```
0x6a464: adr  x1, #0xec8a0          ; CFSTR("IOMatchCategory")
0x6a46c: mov  x0, x21               ; caller key
0x6a470: bl   #0xb5830              ; CFEqual through authenticated GOT stub
0x6a474: cbz  w0, #0x6a4e0          ; crash frame's return address
```

其中 0xb5830 的 stub 是：

```
0xb5830: adrp x17, #0xe8000
0xb5834: add  x17, x17, #0xa8       ; GOT slot 0xe80a8
0xb5838: ldr  x16, [x17]
0xb583c: braa x16, x17              ; address-authenticated branch
```

同族 stub：CFGetTypeID=0xb5840（0xe80b0），CFStringGetTypeID=0xb59c0（0xe8170），
IORegistryEntrySearchCFProperty=0xb5dd0（0xe8378）。它们都用 `ldr x16; braa x16,x17`。
从崩溃 pc 在 CFEqual 内部约 +0x2fc（而非 `braa` 指令处）看，问题**不是** “GOT 指针在
进入 CFEqual 时即认证失败”那么简单；需要 CFEqual 内部的反汇编才能继续定位。

**THEORY：** CFEqual 的字符串比较路径可能触发了一个与特定 CFString 子类/状态有关的
PAC trap；现有证据不足，不能断言是 hook 传入参数的问题，也不能直接改 hook。

## 尝试 lldb 未成功（没有持久改动）

- `/usr/bin/lldb` 是 xcrun shim，加载 CLT `libxcrun.dylib` 失败；
- 直接运行 CLT 的 lldb 报
  `Library not loaded: @rpath/LLDB.framework/Versions/A/LLDB ... code signature invalid`；
- 对 `LLDB.framework` 和其 `Versions/A/LLDB` 运行 `sign_installed.sh` 都未产生
  newly-trusted（前者 skipped=6，后者日志 `skip (not found)`）；因此设备仍没有可用 lldb。
- CoreFoundation 在 dyld shared cache，不在文件系统里，无法直接下载文件来反汇编。

## 当前状态与下一步

`networksetup`/`diskutil` 的 crash 仍保持：共同的 `CFEqual + 0x2FC`、ESR PAC trap DA。
本轮没有修改 libmachook 或任何设备状态。下一步可用以下路径之一继续：

1. 从 dyld shared cache 提取 CoreFoundation 的文本段，或让 lldb/LLDB.framework 可用后，
   反汇编 `CFEqual + 0x2FC`，确认是哪个 CF 内部访问触发认证失败；
2. 用一个最小的 arm64e 测试程序调用同样的 `CFEqual` 参数做 A/B；
3. 不要在没有内部证据前替换/禁用 libmachook hook。

证据：`round37_disasm_hook.txt`、`round37_disasm_stubs.txt`、`round37_lldb_*.txt`、
`round37_sign_lldb*.txt`；脚本 `scripts/libmachook/round37_disasm_hook.py`、
`round37_disasm_stubs.py`。

## Round 25 结果

从 dyld shared cache 抽取 CFEqual 后确认：`CFEqual+0x2FC` 的 `brk #0xc472` 是
`autda` 校验 libmachook `CFSTR("IOMatchCategory")` 的 isa 失败后触发。
已在 `MacWSIOKitRegistry.m` 移除该路径上的 CFSTR/CFEqual 调用、改用 C 字符串比较和
动态 CFString，重建 libmachook 后 `networksetup -listallhardwareports` 与
`diskutil info` 恢复。详见
[LIBCMACHOOK_CFSTR_FIX_20261223.md](LIBCMACHOOK_CFSTR_FIX_20261223.md)。
