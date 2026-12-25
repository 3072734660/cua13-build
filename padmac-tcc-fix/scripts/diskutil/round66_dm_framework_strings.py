import re
p='/System/Library/PrivateFrameworks/DiskManagement.framework/DiskManagement'
b=open(p,'rb').read()
print('size',len(b),flush=True)
ss=sorted(set(x.decode('ascii','ignore') for x in re.findall(rb'[ -~]{6,}',b)))
hits=[s for s in ss if ('diskmanagement' in s.lower() or 'diskmanagementd' in s.lower() or 'com.apple' in s.lower()) and any(k in s.lower() for k in ['service','xpc','diskmanagement','xpc_service','mach'])]
print('service-like hits',len(hits))
for s in hits[:120]: print(s[:400])
print('--- Server not available nearby strings ---')
for i,s in enumerate(ss):
    if 'Server not available' in s or 'DiskManagement session' in s:
        print(ss[max(0,i-5):i+8])
