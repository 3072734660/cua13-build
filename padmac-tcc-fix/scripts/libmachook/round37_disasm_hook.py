import os
import struct
import sys
from pathlib import Path

sys.path.insert(0, os.path.join(os.environ.get("TEMP", ""), "pycapstone"))
import capstone

path = Path("ipadpro/compatfix_20261220/round32_libmachook_device.dylib")
data = path.read_bytes()
magic = struct.unpack_from("<I", data, 0)[0]
print("magic", hex(magic), "size", len(data))
assert magic == 0xFEEDFACF
ncmds = struct.unpack_from("<I", data, 16)[0]
print("ncmds", ncmds)
segments = []
p = 32
for _ in range(ncmds):
    cmd, cs = struct.unpack_from("<II", data, p)
    if cmd == 0x19:  # LC_SEGMENT_64
        segname = data[p+8:p+24].split(b"\0")[0].decode("ascii", "replace")
        vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, p+24)
        segments.append((segname, vmaddr, vmsize, fileoff, filesize))
    p += cs

for s in segments:
    print(s[0], hex(s[1]), hex(s[2]), hex(s[3]), hex(s[4]))

text = next(s for s in segments if s[0] == "__TEXT")
def file_to_vm(off):
    for segname, vmaddr, vmsize, fileoff, filesize in segments:
        if fileoff <= off < fileoff + filesize:
            return vmaddr + (off - fileoff)
    return None

start = 0x6A404
print("start", hex(start), "vm", hex(file_to_vm(start)))
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_ARM)
md.detail = True
for insn in md.disasm(data[start:start + 0x280], 0x6A404, count=160):
    extra = ""
    if insn.mnemonic in ("bl", "blr", "b", "braa", "brab", "blraa", "blrab", "ret", "adrp", "ldr", "ldur") and insn.operands:
        for op in insn.operands:
            if op.type == capstone.arm64.ARM64_OP_IMM:
                extra += f" imm={op.imm:#x}"
    print(f"{insn.address:#x}: {insn.mnemonic:8} {insn.op_str}{extra}")
