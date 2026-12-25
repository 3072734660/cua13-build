# iPad DSH llm 的 MLX：trustcache 修复加载、CPU-only 0.29.3 运行（2026-12-25）

**结论：MLX 在 padmac 上现在能 `import mlx.core` 并真正计算。** 采用的办法分两层：

1. 对旧会话里安装的官方 arm64 wheel（`mlx 0.29.3`）补上 trustcache，并放宽它的
   macOS 13.4 Python 版本门禁。结果 **import、设备查询、CPU 标量操作可用**，但该 wheel
   的 Metal 内核报 `Target OS is incompatible`；即使 `set_default_device(mx.cpu)`，官方
   wheel 的同步仍走坏的 `MTLSharedEvent`，`eval` 会 `[Event::wait] Timed out`。
2. 用本轮修好的 CMake + AppleClang 14 在设备上从源码构建 **`MLX_BUILD_METAL=OFF`** 的
   0.29.3；它改用 `no_gpu` 的 `condition_variable` 事件实现。这个 CPU-only 版本已通过
   float32/float16 matmul、exp、sum、linalg.norm、`mlx.nn.Linear` 前向和
   `nn.value_and_grad` 反向。现已把它设为 `mlxlib` 默认，并让 llm-tools venv 直接可导入。

> 修复的是 MLX 核心库的加载/运行，**不是** Metal GPU 加速，也不是把 llm 的 3 亿参数
> PyTorch 模型完整移植到 MLX。CPU-only 版本适合验证和跑通小算子；全模型吞吐未测。

## 1. 从 iPad DSH 会话读到的原始反馈

- `llm` 工作区实际讨论 MLX 的是 `session-e3ee4070-f79a-4737-bf79-d9ad326010aa`。
  2026-12-24 12:25 用户问“帮我进行 mlx（MacBook）适配，并在本机运行试试看（应该是在
  ipad 的 padmac 下）”；12:39 的最终回复说：
  - `mlx 0.29.3` 强制安装了 `macosx_13_0_arm64` wheel（iPad 平台 tag 是
    `macosx_13_0_ipad13,5`，默认 pip 找不到，需 `--platform macosx_13_0_arm64 --trusted-host`）；
  - 直接导入报 `code signature invalid`；`codesign` 重签/去签后 `import mlx.core` 或
    `ctypes.CDLL(libmlx.dylib)` 出现 SIGBUS；
  - 旧版 0.19.3 也一样；torch MPS 报 `MPSLibrary.mm:550 ... unable to load function
    NDArrayMatrixMultiplyNNA14`，torch CPU 则正常（载入 best.pt 约 9 秒、4 token forward
    约 1.7 秒）。
- 同一会话里的可复现路径：
  - 官方 wheel 解到 `/private/var/root/Desktop/llm-tools/mlxlib`（124MB，含 `mlx/core.cpython-313-darwin.so`、`mlx/lib/libmlx.dylib`、`mlx/lib/mlx.metallib`）；
  - Python 是 `/private/var/root/Desktop/llm-tools/venv/bin/python`（3.13.12），调用时用
    `PYTHONPATH=.../mlxlib`；
  - 0.19.3 旧版解到 `mlxlib_old`（86MB），也失败。
- `llm` 工作区最新 mtime 的 `session-fe0c7c36…` 只是继承上下文，搜索到的 MLX 命中是历史
  摘要；真正的故障对话在 `e3ee…`。`stellaros` 工作区见
  [CMAKE_3_31_INSTALL_20261225.md](CMAKE_3_31_INSTALL_20261225.md)。

## 2. 之前的会话漏看了 8 份 Python 崩溃报告

旧会话只在 chroot 的 `~/Library/Logs/DiagnosticReports` 找 `.ips`（为空）。实际在 iOS 宿主
的 `/private/var/mobile/Library/Logs/CrashReporter/` 有 8 份与 00:29–00:33 MLX 测试逐秒
对应的 `Python-2026-12-25-*.ips`；本轮下载后解析（`evidence/round51_Python-*.ips`、
`round51_mlx_crash_stacks.txt`）：

- 代表 `Python-2026-12-25-002941.ips`（pid 56614，00:29:38）：
  `EXC_BAD_ACCESS` / `SIGBUS` / `KERN_PROTECTION_FAILURE at 0x10c1524c4`，faultingThread 0，
  栈顶 `libmlx.dylib+0x71e4c4 _GLOBAL__sub_I_fft.cpp+0`，下面全是 dyld 的
  `runInitializersBottomUp`，最后是 Python `dlopen`。
- `vmRegionInfo` 原文：libmlx 的 `__TEXT 0x10ba34000-0x10c784000 [13.3M] **r--/rw-** SM=COW
  .../libmlx.dylib`。即**代码页没有 X 执行权限**，PC 正好是 `base+0x71e4c4`。
- 本地反汇编确认 `_GLOBAL__sub_I_fft.cpp` 从 `0x71e4c4` 开始：
  `stp x29,x30,[sp,#-0x10]! ; mov x29,sp ; bl #0xbdbf00 ...`。它只是一个 C++ 全局初始化器，
  **不是算法内核或 Metal 代码**。`codesign --remove-signature` 后文本段变成不可执行是 SIGBUS
  的直接原因；而先前 ad-hoc 签的版本只是没有被 iOS trustcache 接受，dlopen 报
  `code signature invalid`。
- 其余报告 00:29:44/48、00:30:26/38、00:32:13/17、00:33:33 分别对应
  ad-hoc 重签、去签 faulthandler、0.19.3、ctypes 测试；不是设备 SpringBoard 崩溃。

## 3. 修加载：现有 ad-hoc CDHash 加 trustcache，然后过 13.4 门禁

### 3.1 trustcache（不改 wheel 内容即恢复可执行段）

当时 `mlxlib` 两个 Mach-O 的实际 CDHash 是：

| 文件 | CDHash |
| --- | --- |
| `mlxlib/mlx/core.cpython-313-darwin.so` | `82aa2d658498f4e903c9cf876c731c1869c5d355` |
| `mlxlib/mlx/lib/libmlx.dylib` | `992ef24ea3f2d90cd50e6b512ed5537f22efe529` |

```
sudo /var/jb/usr/bin/jbctl trustcache add 82aa2d658498f4e903c9cf876c731c1869c5d355  # rc0
sudo /var/jb/usr/bin/jbctl trustcache add 992ef24ea3f2d90cd50e6b512ed5537f22efe529  # rc0
```

之后 SIGBUS 消失：`import mlx.core` 不再在 `dlopen` 的初始化器崩，而是走到下一层 Python
检查（`mlx/_os_warning.py:7`）：

```
ImportError: Only macOS 13.5 and newer are supported, not 13.4
```

旧版 0.19.3 此前被 `codesign --remove-signature` 后无 CDHash，重做
`codesign --force --sign -` 后是 `beaee023e16af2dfd9dc511c3e6d8a19c0d94357`（core）与
`9d82edd97f1f604ef89d3637d5d7a919af7f7f32`（libmlx）；备份整个旧目录为
`mlxlib_old.pre-tc-20261225` 后再加 trustcache，也通过了同一门禁。旧版同样只修到了 import，
Metal 计算仍报同样错误（见下）。

### 3.2 版本门禁的最小补丁

`mlxlib/mlx/_os_warning.py` 原文件 sha256 `7bdd4fd41047a617ec84f7eb214cde3aaa3c3e4c932550468bae1204d1df6550`
（303 B），原逻辑：

```python
if (major, minor) < (13, 5):
    raise ImportError(f"Only macOS 13.5 and newer are supported, not {major}.{minor}")
```

padmac 的 `platform.mac_ver()` 报 13.4（iPadOS 16.3.1）。本机把阈值改为 `(13, 4)` 并注明
这是 padmac 的 13.4 兼容层（13.4 下是否安全由后续真实运行验证，而不是假装系统是 13.5）。
备份 `_os_warning.py.pre-134-20261225`，补丁后 sha256
`b0384a333ad86b91e67b89797486aef46b7b015394cbd118d0bbcc21ae43f86c`（506 B）；0.19.3 的
同名文件也拷贝了同一补丁。这是纯 Python 文件，不影响 Mach-O 签名/trustcache。

### 3.3 结果：import 与设备查询成功

```
MLX_IMPORT_OK 0.29.3
DEFAULT_DEVICE Device(gpu, 0)
mx.metal.device_info() = {'resource_limit': 499000, 'max_buffer_length': 4121755648,
  'architecture': 'applegpu_g13g', 'memory_size': 16487071744,
  'max_recommended_working_set_size': 10991386624, 'device_name': 'Apple M1'}
```

`mx.array([1.0,2.0,3.0]).tolist()` → `[1.0, 2.0, 3.0]`。说明 CPU↔Metal copy 可做，但一碰到
计算/pipeline 编译就失败。

## 4. 官方 wheel 的 Metal 计算为何仍不能用

在 0.29.3、默认 GPU 下：

```
mx.ones((64,64),dtype=mx.float32) @ ...
RuntimeError: [metal::Device] Unable to load kernel s_copyfloat32float32
Target OS is incompatible.
```

简单 `a+1.0` 也是 `[metal::Device] Unable to load kernel vs_Addfloat32 / Target OS is
incompatible.`。0.19.3 的 matmul 也报同样 `s_copyfloat32float32`。两个 wheel 的
`mlx.metallib` 尺寸分别是 104,692,148 / 72,164,496 B；MLX Python 自己要求 macOS ≥13.5，
这与 padmac 报 13.4 时 Metal 拒绝内核的目标 OS 一致。更底层的最小 OS 元数据我们本轮没有
逆出来（只做了崩溃/库级确认），所以修复选择走 CPU-only，而不修改 Apple Metal 内核或伪装
整机版本。

**为什么不能只 `mx.set_default_device(mx.cpu)`？** 试过：默认设备确实变成 `Device(cpu, 0)`，
但 `mx.eval(c)` 报 `RuntimeError: [Event::wait] Timed out`。MLX 0.29.3 源码
`mlx/backend/metal/event.cpp:9-27` 的 Event 在 Metal-enabled build 中无条件用
`MTL::SharedEvent`，CPU 流的 `signal` 调 `setSignaledValue`、`wait` 调
`waitUntilSignaledValue`；在 padmac 的 Metal 上这个共享事件没有工作。`MLX_BUILD_METAL=OFF`
的 build 才改用 `mlx/backend/no_gpu/event.cpp` 的 mutex+condition_variable（`EventCounter`），
不依赖 MTLSharedEvent/Metal 内核。这也是要完整 CMake 构建的原因。

## 5. CPU-only 0.29.3 源码构建（成功）

### 5.1 源码与依赖

- 源码：MLX v0.29.3 tag tarball（`mlx-src-v0.29.3.tar.gz` 3,118,946 B，macOS 自带 tar 解压），
  放到 `/private/var/root/Desktop/llm-tools/mlx-src-0.29.3`；其中
  `python/mlx/_os_warning.py` 已拷入 §3.2 的 13.4 补丁。
- venv `/private/var/root/Desktop/llm-tools/venv`：原有 `setuptools 84.2.1`、`numpy 2.5.5`、
  `packaging 26.4`；本轮补装 `nanobind==2.4.0`、`wheel==0.48.0`，并从已下载的 CMake 3.31.6
  wheel 把 `cmake` Python 包也装进 venv（§CMake 文档）。
- 设备上 CMake FetchContent 下载 GitHub 时 TLS 报 status 60，故在主机经代理预取并上传：
  `json v3.11.3`（110,988 B，源码含 single_include）与 `fmt 10.2.1`（854,665 B），解到
  `/.../llm-tools/mlx-deps/{json,fmt}`。`MLX_BUILD_GGUF=OFF` 省去 gguflib 的 git 拉取；本轮
  这个 CPU 版本**没有 GGUF 读取支持**，safetensors 保持默认开启。
- CMAKE_ARGS：
  `-DMLX_BUILD_METAL=OFF -DMLX_BUILD_GGUF=OFF
   -DFETCHCONTENT_SOURCE_DIR_JSON=/.../mlx-deps/json
   -DFETCHCONTENT_SOURCE_DIR_FMT=/.../mlx-deps/fmt
   -DPython_EXECUTABLE=/.../venv/bin/python -DCMAKE_BUILD_TYPE=Release`
- 环境：`PYPI_RELEASE=1`（tarball 非 git，否则 setup.py `git rev-parse` 取版本失败）、
  `CMAKE_GENERATOR=Ninja`、`CMAKE_BUILD_PARALLEL_LEVEL=5`。

### 5.2 失败与解决链（都实际遇到）

1. **pip 默认用 Unix Makefiles**：选中坏的 `/usr/bin/make`，`xcrun ... libxcrun` 失败。
   `export CMAKE_GENERATOR=Ninja` 后绕过。
2. **nlohmann/json FetchContent TLS status 60**：改用本地上传的 json/fmt 源码目录
   （`FETCHCONTENT_SOURCE_DIR_*`），关 GGUF 后无网络依赖。
3. 编译到 `[108/114] Linking CXX shared library libmlx.dylib` 成功，`[109/114]` 建 nanobind
   静态库时 `/usr/bin/ar ... libnanobind-static.a` 失败（libxcrun）。CLT ar/LLVM18 llvm-ar
   启动被 AMFI 杀 rc137；给 llvm-ar 副本签名并加 trustcache 后可用（CDHash
   `9a05b283f46243fe55f98e74606601bc23459e4f`）。CMake 缓存里 CMAKE_AR 被先前探测写进
   `CMakeFiles/3.31.6/CMakeCXXCompiler.cmake`，所以重新 `-DCMAKE_AR` 不会改；本轮把该文件、
   C 对应文件、`CMakeFiles/rules.ninja` 里的 `/usr/bin/ar|ranlib` 换成已签路径后续建（详见
   CMake 文档；工作后也已把 `ar/ranlib` 做成全局 `/usr/local/bin` 链接）。
4. nanobind 静态库建好后，链接 Python 扩展因 `-flto=thin` 报
   `ld: could not process llvm bitcode object file ... libLTO.dylib could not be loaded`。
   备份 `python/src/CMakeLists.txt.pre-no-lto-20261225`，从 `nanobind_add_module(core ...)`
   的选项里移除单个 `LTO` 行（保留 `NB_STATIC/STABLE_ABI/NOMINSIZE/NB_DOMAIN`），重新配置后
   只重编 22 个 Python 绑定对象（libmlx 的 143 个 C++ 对象未重编），link 成功。

最终 `cmake --build B --target install` **BUILD_INSTALL_RC=0**（install 阶段还打印了一条
xcrun noise，但安装文件完整，随后验证可导入可计算）。没有改 Metal 或系统二进制。

### 5.3 产物与签名

- 编译后安装树：`/private/var/root/Desktop/llm-tools/mlx-src-0.29.3/build/lib.macosx-10.13-universal2-cpython-313/mlx`；
  复制到 `/private/var/root/Desktop/llm-tools/mlxlib_cpu/mlx`。
- `mlxlib_cpu/mlx/core.cpython-313-darwin.so`：1,356,375 B，sha256
  `770e8637c4bcf30c04ba9bb0076ed8afb8a985c4ffa4160a1420d0ff29a95ba5`。
- `mlxlib_cpu/mlx/lib/libmlx.dylib`：17,940,681 B，sha256
  `4c654cab296755ca91ff317e5e758049eeb0a29bd81874908dd8b2231247931b`。
- 两者链接器给出 ad-hoc linker-signed；加入 trustcache（`jbctl trustcache add` rc0）的 CDHash：
  core `9671a80257dfff3301e3c675ff32c1e2ff120a7e`，libmlx
  `c4ee7001606746922a006f26483ca6bc1529e14f`。trustcache 重启会丢，若重现 code
  signature invalid 需重新 add 这两个 hash（或重跑 `sign_installed.sh` 该目录）。
- build 过程中另为 `/usr/bin/ar` 的缺口签了 `llvm-ar`：全局持久副本在
  `/opt/local/libexec/padmac-llvm-ar/`，见 CMake 文档。它是构建期依赖，不是 MLX runtime。

## 6. 最终运行验证（CPU-only 默认）

改默认前先做备份与切换：

```
# 原官方 Metal wheel 目录（里面 _os_warning.py 已打 §3.2 门禁）：
mv mlxlib mlxlib_metal_wheel_0.29.3
ln -s mlxlib_cpu mlxlib
# venv 里 root 是 default 的 .pth，让 `venv/bin/python` 无需 PYTHONPATH：
echo /private/var/root/Desktop/llm-tools/mlxlib_cpu \
  > venv/lib/python3.13/site-packages/mlx_cpu.pth
```

结果：

```
# 旧会话的写法（mlxlib 现在是 CPU 构建的 symlink）
PYTHONPATH=/private/var/root/Desktop/llm-tools/mlxlib \
  /private/var/root/Desktop/llm-tools/venv/bin/python ...
=> 0.29.3 Device(cpu, 0) False
=> matmul 16.0  MLX_PREVIOUS_PATH_OK

# 普通 venv 调用（无 PYTHONPATH，靠 .pth）
.../venv/bin/python -c "import mlx.core as mx; ..."
=> 0.29.3 Device(cpu, 0) False
=> matmul 32.0  MLX_VENV_DEFAULT_OK
```

完整 CPU smoke（`round51_mlx_cpu_smoke2.txt`）：

```
version 0.29.3 default Device(cpu, 0) metal_available False
float32 matmul 64.0 sec 0.001
float16 matmul 64.0 sec 0.002
exp_sum 5171507.0
sum 1024.0
linalg_norm 5.0
MLX_CPU_COMPUTE_OK    # python rc 0
```

`mlx.nn` 前向与 `nn.value_and_grad`（`round51_mlx_cpu_nn_smoke.txt`）：
`nn_forward (8,2) mlx.core.float32 -1.235...`，`nn_loss 0.3469... grad_keys 2`，
`MLX_NN_CPU_OK rc 0`。设备 `uptime` 仍是已启动 15 天，SpringBoard 仍 PID 84802，无残留
mlx/cmake 进程；没有重启/respring/改 SpringBoard。

## 7. 回滚与证据

- 切回原官方 Metal wheel（只能 import，不能 compute）：
  ```bash
  cd /private/var/root/Desktop/llm-tools
  rm mlxlib                         # 目前只是 symlink
  mv mlxlib_metal_wheel_0.29.3 mlxlib
  rm -f venv/lib/python3.13/site-packages/mlx_cpu.pth
  ```
- 若要完全撤回 MLX 门禁补丁：把备份 `_os_warning.py.pre-134-20261225` 覆盖回去（原 303B）；
  `mlxlib_old.pre-tc-20261225` 是旧版重签前完整副本。
- trustcache 不能在本 boot 撤销；重启自然消失并重新需要加当前用到的 MLX/llvm-ar hashes。
- 本轮新增证据文件（`padmac-tcc-fix/evidence/`）：
  - 8 份 `round51_Python-2026-12-25-*.ips`；`round51_mlx_crash_stacks.txt`、
    `round51_mlx_artifacts.txt`、`round51_mlx_cdhash.txt`、`round51_mlx_trustcache_test.txt`、
    `round51_mlx_version_gate_read.txt`、`round51_mlx_patch_test.txt`、
    `round51_mlx_compute_test.txt`、`round51_mlx_gpu_ops_test.txt`、
    `round51_mlx_old_test.txt`、`round51_mlx_cpu_test.txt`、`round51_mlx_metallib_probe.txt`；
  - `round51_mlx_source_extract.txt`、`round51_mlx_deps_extract.txt`、
    `round51_mlx_build_preflight.txt`、`round51_mlx_cpu_prebuild.txt`、
    `round51_mlx_cpu_build3.log`/`round51_mlx_cpu_finish2.log`（成功日志；第一次失败的
    两个日志也在）、`round51_mlx_cpu_stage.txt`、`round51_mlx_cpu_smoke.txt`、
    `round51_mlx_cpu_smoke2.txt`、`round51_mlx_cpu_nn_smoke.txt`、
    `round51_mlx_cpu_finish_nolto.txt`、`round51_mlx_make_default.txt`、
    `round51_ar_probe.txt`、`round51_ar_debug.txt`、`round51_sign_llvm_ar.txt`、
    `round51_ar_global.txt`、`round51_final_verify.txt`。
  - 可重放脚本在 `scripts/cmake_mlx/`：`round51_mlx_cpu_build.sh`（完整构建命令链）等，
    均带本轮 `round51_` 前缀，便于对照证据。
