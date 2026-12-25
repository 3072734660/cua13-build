import zipfile, os, sys
whl = '/private/tmp/cmake-wheel-20261225/cmake-3.31.6-py3-none-macosx_10_10_universal2.whl'
dst = '/opt/local/libexec/cmake-3.31.6'
if os.path.exists(dst):
    print('destination already exists:', dst); sys.exit(2)
os.makedirs(dst)
with zipfile.ZipFile(whl) as z:
    infos = z.infolist()
    for info in infos:
        name = info.filename
        if name.startswith('/') or '..' in name.split('/'):
            raise SystemExit('unsafe zip entry ' + name)
        z.extract(info, dst)
        path = os.path.join(dst, name)
        mode = (info.external_attr >> 16) & 0o7777
        if mode and not info.is_dir():
            try: os.chmod(path, mode)
            except OSError as e: print('chmod fail', path, e)
print('extracted entries', len(infos), 'to', dst)
for n in ('cmake', 'ctest', 'cpack', 'ccmake'):
    p = os.path.join(dst, 'cmake', 'data', 'bin', n)
    print(n, os.path.exists(p), oct(os.stat(p).st_mode & 0o777) if os.path.exists(p) else '')
