import sys, os, struct
sys.path.insert(0, os.path.join(os.environ.get('TEMP',''), 'pycapstone'))
from capstone import *
from capstone.arm64 import *
p='ipadpro/compatfix_20261220/round55_od_arm64e.macho'
b=open(p,'rb').read()
st=0x100003104; en=0x100067c58
md=Cs(CS_ARCH_ARM64, CS_MODE_ARM); md.detail=True; md.skipdata=True
ins=list(md.disasm(b[st-0x100000000:en-0x100000000], st))
print('instructions', len(ins))
for i,x in enumerate(ins):
    hit=False; page=None
    if x.mnemonic=='adrp' and len(x.operands)>=2:
        page=x.operands[1].imm
        if 0x100098000 <= page < 0x100099000: hit=True
    if hit or '#0x981b0' in x.op_str.lower() or '0x1000981b0' in x.op_str.lower():
        lo=max(0,i-4); hi=min(len(ins),i+8)
        print('\n--- around',hex(x.address),'---')
        for y in ins[lo:hi]: print(f'{y.address:x}: {y.mnemonic:8s} {y.op_str}')


