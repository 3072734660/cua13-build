import os
B = '/private/var/root/Desktop/llm-tools/mlx-src-0.29.3/build/temp.macosx-10.13-universal2-cpython-313/mlx.core'
AR = '/private/tmp/round51_llvm_ar/llvm-ar'
RANLIB = '/private/tmp/round51_llvm_ar/llvm-ranlib'
files = [os.path.join(B, 'CMakeFiles/3.31.6/CMakeCCompiler.cmake'),
         os.path.join(B, 'CMakeFiles/3.31.6/CMakeCXXCompiler.cmake'),
         os.path.join(B, 'CMakeFiles/rules.ninja')]
for p in files:
    s = open(p).read()
    a = s.count('/usr/bin/ar'); r = s.count('/usr/bin/ranlib')
    s = s.replace('/usr/bin/ar', AR).replace('/usr/bin/ranlib', RANLIB)
    open(p, 'w').write(s)
    print(os.path.basename(p), 'replaced ar', a, 'ranlib', r)
