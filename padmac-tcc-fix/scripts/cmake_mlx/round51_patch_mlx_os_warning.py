import os, hashlib, shutil, sys
p = '/private/var/root/Desktop/llm-tools/mlxlib/mlx/_os_warning.py'
backup = p + '.pre-134-20261225'
orig = open(p, 'rb').read()
print('before sha256', hashlib.sha256(orig).hexdigest(), 'size', len(orig))
if not os.path.exists(backup):
    shutil.copy2(p, backup)
s = orig.decode('utf-8')
old = '    if (major, minor) < (13, 5):\n'
new = ('    # padmac iPadOS 16.3.1 reports platform.mac_ver() == 13.4; the\n'
       '    # 0.29.3 MLX wheel otherwise raises before reaching Metal. Allow\n'
       '    # 13.4 on this compatibility layer and test actual operations.\n'
       '    if (major, minor) < (13, 4):\n')
if old in s:
    s = s.replace(old, new, 1)
    open(p, 'w', encoding='utf-8').write(s)
    print('patched')
elif new in s:
    print('already patched')
else:
    print('old gate not found'); sys.exit(1)
after = open(p, 'rb').read()
print('after sha256', hashlib.sha256(after).hexdigest(), 'size', len(after))
print('backup', backup, os.path.exists(backup))
