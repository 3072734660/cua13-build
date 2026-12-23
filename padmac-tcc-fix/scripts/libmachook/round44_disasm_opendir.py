import os
import sys

sys.path.insert(0, os.path.join(os.environ.get("TEMP", ""), "pycapstone"))
import capstone

allbytes = open("ipadpro/compatfix_20261220/round44_opendirectoryd_bin", "rb").read()
slice_off = 0x114000  # arm64e slice of the fat binary
b = allbytes[slice_off:]
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_ARM)
md.detail = True
start = 0x47180
end = 0x47430
for ins in md.disasm(b[start:end], start):
    mark = "  <== FAULT PC" if ins.address == 0x47404 else ""
    raw = " ".join(f"{x:02x}" for x in ins.bytes)
    print(f"{ins.address:06x}: {raw:28} {ins.mnemonic:8} {ins.op_str}{mark}")
