# 修复 iPad DSH stellaros 的 CMake：3.31.6 安装 + 默认 cc/c++ 包装（2026-12-25）

**结论：`cmake` 现在在 iPad chroot 默认 PATH 中可用，四个工具都返回 3.31.6，并且真实
`cmake -G Ninja` configure/build/run 一个 C 工程成功。** 2026-12-24 的 stellaros 旧会话里
`cmake` 确实完全没有安装；本轮还发现，即使装好 CMake，默认 `/usr/bin/cc` 仍会因
`libxcrun` 架构不匹配而失败，因此同时补了 `/usr/local/bin/cc`、`/usr/local/bin/c++` 两个
薄包装。没有改 `/usr/bin` 里的系统文件。

## 1. 从 iPad DSH 会话读到的原始反馈

在 iPad 的 `/private/var/root/.dsh/sessions` 中扫描了 `llm`、`stellaros` 两个工作区的全部
会话记录（`session.v4.jsonl.zstd`）。

- `llm` 工作区的故障讨论在 `session-e3ee4070-f79a-4737-bf79-d9ad326010aa`（不是 mtime 最新
  的 `session-fe0c7c36…`，后者只是继承了旧轮次上下文）。它在本地时间 2026-12-24 12:25 收到
  “帮我进行 mlx（MacBook）适配，并在本机运行试试看（应该是在 ipad 的 padmac 下）”，最后在
  12:39 的回复里明确说：MLX 0.29.3 已强制安装到
  `/private/var/root/Desktop/llm-tools/mlxlib`，但导入要么 `code signature invalid`，要么在
  `codesign --remove-signature` 后 SIGBUS；torch CPU 可用，torch MPS 同样报 MPSLibrary 错误。
  MLX 的完整诊断见 [MLX_LOAD_CPU_ONLY_20261225.md](MLX_LOAD_CPU_ONLY_20261225.md)。
- `stellaros` 工作区 `session-9998a02c-e0c7-488f-9948-800b13a8b3d6`（2026-12-23 10:25:53 的
  tool/result，seq 45838）运行 `cmake --version` 的原样输出是
  `bash: cmake: command not found`，同一个结果里 `ninja --version` 为
  `1.13.0.git.kitware.jobserver-pipe-1`，Apple clang 是 `14.0.3`。当前仍在推进的
  `session-7db07652-948f-421d-8314-9fe4e9737c7d` 的 round 50 又记录了 `/usr/bin/make` 因
  xcrun/libxcrun 无法运行。
- 因此这项不是“CMake 配错参数”，而是两层环境缺口：**CMake 没安装**，以及即便装了，
  **默认 C/C++ 编译器驱动 `/usr/bin/cc`、`/usr/bin/c++` 不可用**。

## 2. 修复前基线

在 `run_bash.sh -c` 默认环境中（PATH 为
`/usr/local/bin:/var/jb/usr/bin:/var/jb/usr/sbin:/var/jb/bin:/usr/bin:/usr/sbin:/bin:/sbin`）：

```
which -a cmake          # 无输出（没有 cmake）
python3 --version       # 3.13.12
which -a cc c++ ...     # 只有 /usr/bin/cc, /usr/bin/c++（没有 /usr/local/bin 包装）
```

`/usr/bin/cc main.c` 即使带 `SDKROOT=...` 也失败于：
`xcrun: error: unable to load libxcrun (dlopen(...libxcrun.dylib...)): fat file, but missing compatible architecture`。
`/usr/local/bin/clang` 是指向 CommandLineTools `clang` 的符号链接（Apple clang 14.0.3），
再加 `SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk`（macosx13.3 SDK）后可以
正常编译、链接并运行简单 C 程序。

## 3. 安装 CMake 3.31.6（Kitware 官方 PyPI wheel）

选择 3.31.6 而不是最新的 4.5.1，因为 MLX 0.29.3 的 `pyproject.toml` 明确要求
`cmake>=3.25,<4.1`，且 3.31 是稳定的 CMake 3 系列版本。

```bash
# 在 iPad chroot 里用现有 Python 3.13 venv 下载（PyPI 的 TLS 需要 trusted-host）
venv/bin/pip download --only-binary=:all: --no-deps \
  --platform macosx_10_10_universal2 --python-version 3.13 --implementation cp --abi cp313 \
  -d /private/tmp/cmake-wheel-20261225 cmake==3.31.6 \
  --trusted-host pypi.org --trusted-host files.pythonhosted.org
```

- 下载文件：`cmake-3.31.6-py3-none-macosx_10_10_universal2.whl`，47,224,338 bytes；wheel
  里的 `cmake/data/bin/cmake` 是 fat Mach-O（x86_64 + arm64 两个 slice）。
- 用 Python `zipfile` 解到 **`/opt/local/libexec/cmake-3.31.6`**（3873 个条目），并保留
  wheel 中的 mode；4 个工具文件大小（bytes）：
  `cmake` 23,762,288、`ctest` 26,066,576、`cpack` 24,600,240、`ccmake` 23,218,208。
- 建全局符号链接（`/usr/local/bin` 是默认 PATH 的第一项）：

```text
/usr/local/bin/cmake  -> /opt/local/libexec/cmake-3.31.6/cmake/data/bin/cmake
/usr/local/bin/ctest  -> /opt/local/libexec/cmake-3.31.6/cmake/data/bin/ctest
/usr/local/bin/cpack  -> /opt/local/libexec/cmake-3.31.6/cmake/data/bin/cpack
/usr/local/bin/ccmake -> /opt/local/libexec/cmake-3.31.6/cmake/data/bin/ccmake
```

### 3.1 AMFI：cmake 保留原签名，ctest/cpack/ccmake 重签

解包后 `cmake --version` 直接 rc 0，但 `ctest --version` / `cpack --version` /
`ccmake --version` 立即 rc **137**（被 AMFI 杀死，没有任何输出）。于是按既有 Perl/Ruby/3D
apps 的同一套工具重签：

```bash
sudo /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh \
  /var/mnt/rootfs/opt/local/libexec/cmake-3.31.6
```

日志（`/var/mobile/round51_sign_cmake.log`）：`newly-trusted=3 already-trusted=1`；`cmake`
的 CDHash 已无需改签（keep），`ctest/cpack/ccmake` 被重签并加 trustcache。之后四个命令
全部打印 `... version 3.31.6` 且 rc 0。

| 工具 | 签名前/后状态 | 当前 CDHash |
| --- | --- | --- |
| cmake | 原签名即被接受 | `3e572bbd069227b8a5dc1427ea56c2dfa0f276b1` |
| ctest | 重签 + trustcache | `32d9a5a7ed1c83fee8228cdf969ee8d371485b70` |
| cpack | 重签 + trustcache | `03e269ce4e3621b1733349eb766294791a3fa98b` |
| ccmake | 重签 + trustcache | `59ed9c724bcc443f1fad704b1537620ab3598c40` |

> trustcache 每次重启可能清空。重启后若 ctest/cpack/ccmake 再次 rc 137，重跑
> `sign_installed.sh` 上述目录即可；CMake 本体即使原签名被接受，也可和安全路径一起重签。
> 本轮没有重启，也没有动 SpringBoard/RunningBoard。

## 4. 默认 cc/c++ 不可用 → `/usr/local/bin` 薄包装

第一次真实 `cmake -S . -B build -G Ninja` 已找到 CMake 并开始测编译器，但 CMake 选中的是
`/usr/bin/cc`，其检测失败，CMake 报 `Check for working C compiler: /usr/bin/cc - broken`，底部
仍是 `xcrun: error: unable to load libxcrun...`。单独设置 `SDKROOT` 并不能救 `/usr/bin/cc`
（它仍要调 xcrun）；而 `/usr/local/bin/clang` + SDKROOT 已验证能编译。

因此新增（不改 `/usr/bin`，可单独删除回滚）：

```sh
# /usr/local/bin/cc
#!/bin/sh
export SDKROOT="${SDKROOT:-/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk}"
exec /usr/local/bin/clang "$@"
```

```sh
# /usr/local/bin/c++
#!/bin/sh
export SDKROOT="${SDKROOT:-/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk}"
exec /usr/local/bin/clang++ "$@"
```

两者 mode 755。`/usr/local/bin` 在 PATH 里排在 `/usr/bin` 前，于是 CMake 自动发现
`/usr/local/bin/cc` / `/usr/local/bin/c++`，不需要每次指定 `CC=/CXX=` 或 export。

### 4.1 默认 ar/ranlib 也不可用（静态库步骤）

可执行程序 smoke 通过后，CMake 构建 MLX 的 Python 绑定静态库时又命中了 `/usr/bin/ar`：
系统 shim 调 xcrun 报同一 `libxcrun` 错；直接试 CLT `ar`、LLVM-18 `llvm-ar` 则启动即被
AMFI 杀 rc137。用 `sign_installed.sh` 对 LLVM-18 `llvm-ar` 的一个副本签名并加入
trustcache（CDHash `9a05b283f46243fe55f98e74606601bc23459e4f`），再把已签名的同一文件放到
持久的 `/opt/local/libexec/padmac-llvm-ar/llvm-ar`，`llvm-ranlib` 是指向它的同目录符号链接。
随后建全局链接：

```text
/usr/local/bin/ar     -> /opt/local/libexec/padmac-llvm-ar/llvm-ar
/usr/local/bin/ranlib -> /opt/local/libexec/padmac-llvm-ar/llvm-ranlib
```

`ar --version`、`ranlib --version` 都是 LLVM 18.1.8 rc0，`command -v ar` 现在是
`/usr/local/bin/ar`。新建的 CMake 静态库工程
（`add_library(stlib STATIC lib.c)` + 可执行文件调用它）已 configure/compile/archive/link
/run 全部成功，输出 `round51 CMake static library smoke ok: 42`，因此不是只验证了无静态库
的基础工程。

## 5. 实测（真实 configure + 编译 + 运行）

在 `/private/tmp/round51_cmake_smoke` 建最小工程（C11，`printf("round51 CMake smoke ok\n")`）：

```
cmake -S . -B build -G Ninja
  -- The C compiler identification is AppleClang 14.0.3.14030022
  -- Check for working C compiler: /usr/local/bin/cc - skipped
  -- Configuring done (9.9s)
  -- Generating done (0.1s)
  => configure rc 0

cmake --build build
  [1/2] Building C object CMakeFiles/smoke.dir/main.c.o
  [2/2] Linking C executable smoke
  => build rc 0

./build/smoke
  round51 CMake smoke ok
  => rc 0

ctest --test-dir build
  => 正常启动，No tests were found（工程没定义测试）
```

同次 `cmake --version`、`ctest --version`、`cpack --version`、`ccmake --version` 都输出
3.31.6 且 rc 0。加入 4.1 的 `ar/ranlib` 后，另一个静态库工程也通过了
（`round51_cmake_static_smoke.txt`）。因此 stellaros 会话里“cmake 不行”的命令层、
编译器层和静态库归档层都已修复。

## 6. 产物 / 回滚 / 证据

- CMake 安装目录：`/opt/local/libexec/cmake-3.31.6`（可 `rm -rf` 并删 4 个 `/usr/local/bin`
  符号链接回滚）。
- 包装：`/usr/local/bin/cc`、`/usr/local/bin/c++`，以及 `ar/ranlib` 的持久副本
  `/opt/local/libexec/padmac-llvm-ar/` 和两个 `/usr/local/bin` 符号链接；删掉符号链接即恢复
  原来“cc/ar 不可用”的状况。
- wheel 保留在 `/private/tmp/cmake-wheel-20261225/`（临时目录；重解包即可重装）。
- 证据（均为设备命令原始输出）：
  - `evidence/round51_cmake_query.txt`、`round51_cmake_download.txt`、
    `round51_inspect_cmake_wheel.txt`、`round51_extract_cmake.txt`
  - `evidence/round51_cmake_link.txt`、`round51_cmake_tools_check.txt`、
    `round51_cmake_sign.txt`
  - `evidence/round51_toolchain_more.txt`、`round51_clang_sdk_test.txt`、
    `round51_cmake_smoke.txt`（初次 cc 失败）、`round51_cmake_smoke_after_wrappers.txt`
  - `evidence/round51_ar_probe.txt`、`round51_ar_debug.txt`、`round51_sign_llvm_ar.txt`、
    `round51_ar_global.txt`、`round51_cmake_static_smoke.txt`
- 相关脚本在 `scripts/cmake_mlx/`：wheel 安装/解包、签名命令、cc/c++ 包装、LLVM ar 签名与
  全局链接、CMake executable/static-library smoke。
- 已知边界：CMake 3.31.6 的 universal2 wheel 证明的是 arm64 运行路径；x86_64 slice 在
  padmac 上不是本设备目标。未测试重启后 trustcache，见上一节恢复命令。
