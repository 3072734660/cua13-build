import zipfile, os, struct
p = '/private/tmp/cmake-wheel-20261225/cmake-3.31.6-py3-none-macosx_10_10_universal2.whl'
with zipfile.ZipFile(p) as z:
    names = z.namelist()
    print('entries', len(names))
    for n in names:
        if '/bin/' in n and 'data/bin/' in n:
            info = z.getinfo(n)
            print(n, info.file_size, oct(info.external_attr >> 16))
    for n in names:
        if n.endswith('data/bin/cmake'):
            b = z.read(n)[:64]
            print('cmake head', b.hex(), 'magic', b[:4].hex())
            if b[:4] in (b'\xca\xfe\xba\xbe', b'\xcf\xfa\xed\xfe'):
                print('arch header ok')
