import os, hashlib
p = '/private/var/root/Desktop/llm-tools/mlx-src-0.29.3/python/src/CMakeLists.txt'
b = p + '.pre-no-lto-20261225'
if not os.path.exists(b):
    open(b, 'wb').write(open(p, 'rb').read())
s = open(p).read()
print('before len', len(s), 'LTO tokens', s.count('\n  LTO\n'))
if '\n  LTO\n' in s:
    s = s.replace('\n  LTO\n', '\n', 1)
    open(p, 'w').write(s)
    print('removed LTO option')
elif 'removed LTO option' in s:
    print('already patched')
else:
    print('LTO token not found as standalone line')
print('after len', len(s), 'contains LTO', ' LTO' in s)
