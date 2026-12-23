import os
import sys
from pathlib import Path

sys.path.insert(0, os.path.join(os.environ.get("TEMP", ""), "pycapstone"))
import capstone

b = Path("ipadpro/compatfix_20261220/round39_cf_text.bin").read_bytes()
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_ARM)
md.detail = True
start = 0xA900
end = 0xAAF0
for insn in md.disasm(b[start:end], start):
    raw = " ".join(f"{x:02x}" for x in insn.bytes)
    # mark address exactly at crash pc
    mark = "  <== CRASH PC" if insn.address == 0xA9E0 else ""
    print(f"{insn.address:06x}: {raw:30} {insn.mnemonic:8} {insn.op_str}{mark}")
