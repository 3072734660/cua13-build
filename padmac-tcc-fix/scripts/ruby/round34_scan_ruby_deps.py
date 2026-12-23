import struct
import tarfile
from collections import Counter, defaultdict
from pathlib import Path

path = Path(r"ipadpro\compatfix_20261220\ruby33-3.3.14_0+yjit.darwin_22.arm64.tbz2")
deps = defaultdict(set)
ok = 0
bad = []

def load_commands(b):
    magic = struct.unpack_from("<I", b, 0)[0]
    if magic in (0xCAFEBABE, 0xCAFEBABF):
        n = struct.unpack_from(">I", b, 4)[0]
        for i in range(n):
            _, _, off, _, _ = struct.unpack_from(">IIIII", b, 8 + i * 20)
            yield from load_commands_one(b, off)
    elif magic == 0xFEEDFACF:
        yield from load_commands_one(b, 0)

def load_commands_one(b, off):
    ncmds = struct.unpack_from("<I", b, off + 16)[0]
    p = off + 32
    for _ in range(ncmds):
        cmd, cs = struct.unpack_from("<II", b, p)
        if cmd in (0x0C, 0x1F, 0x20):
            noff = struct.unpack_from("<I", b, p + 8)[0]
            yield b[p + noff:p + cs].split(b"\0")[0].decode("utf-8", "replace")
        p += cs

with tarfile.open(path, "r:bz2") as t:
    for m in t:
        if not (m.name.endswith(".bundle") or m.name.endswith(".dylib")):
            continue
        if m.size == 0 or not m.isfile():
            continue
        b = t.extractfile(m).read()
        try:
            ok += 1
            for d in load_commands(b):
                if not (d.startswith("/System/") or d.startswith("/usr/lib/") or
                        d.startswith("/opt/local/lib/libruby") or d == m.name[2:] or
                        d.endswith("/" + m.name.rsplit("/", 1)[-1])):
                    deps[d].add(m.name)
        except Exception as e:
            bad.append((m.name, str(e)))

print("parsed", ok, "bad", len(bad))
for d, users in sorted(deps.items()):
    print(d, "used by", len(users), "e.g.", next(iter(users)))
print("BAD", bad[:5])
