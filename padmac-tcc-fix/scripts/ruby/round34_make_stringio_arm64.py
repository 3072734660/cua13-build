#!/usr/bin/env python3
import pathlib
import struct
import sys

src = pathlib.Path(sys.argv[1])
dst = pathlib.Path(sys.argv[2])
data = bytearray(src.read_bytes())
magic = struct.unpack_from(">I", data, 0)[0]
print(f"input {src.name}: magic={magic:#x} bytes={len(data)}")
if magic != 0xCAFEBABE:
    raise SystemExit("not a fat file")
nfat = struct.unpack_from(">I", data, 4)[0]
changed = 0
for i in range(nfat):
    fat_off = 8 + i * 20
    cputype, cpusubtype, offset, size, align = struct.unpack_from(">IIIII", data, fat_off)
    if cputype == 0x0100000C and (cpusubtype & 0xFF) == 2:
        mach_cputype, mach_subtype = struct.unpack_from("<II", data, offset + 4)
        print(f"finding arm64e slice i={i} fat_sub={cpusubtype:#x} mach_sub={mach_subtype:#x} offset={offset:#x}")
        struct.pack_into(">I", data, fat_off + 4, 0)
        struct.pack_into("<I", data, offset + 8, 0)
        changed += 1
if changed != 1:
    raise SystemExit(f"expected one arm64e slice, changed {changed}")
dst.write_bytes(data)
print(f"wrote {dst} sha256 {__import__('hashlib').sha256(data).hexdigest()}")
