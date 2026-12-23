import os
import struct
import sys
from pathlib import Path

sys.path.insert(0, os.path.join(os.environ.get("TEMP", ""), "pycapstone"))
import capstone

data = Path("ipadpro/compatfix_20261220/round32_libmachook_device.dylib").read_bytes()
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_ARM)
for start in (0xB5830, 0xB5840, 0xB59C0, 0xB5DD0):
    print(f"--- stub {start:#x} ---")
    for i, insn in enumerate(md.disasm(data[start:start+40], start)):
        print(f"{insn.address:#x}: {insn.mnemonic:8} {insn.op_str}")
        if i >= 5:
            break

# decode possible adrp + ldr pairs to show target VM address
def signed(val, bits=21):
    if val & (1 << (bits - 1)):
        val -= 1 << bits
    return val

for start in (0xB5830, 0xB5840, 0xB59C0, 0xB5DD0):
    insns = list(md.disasm(data[start:start+28], start))
    adrp = next((i for i in insns if i.mnemonic == "adrp"), None)
    if adrp:
        print("stub", hex(start), "adrp", adrp.op_str)
