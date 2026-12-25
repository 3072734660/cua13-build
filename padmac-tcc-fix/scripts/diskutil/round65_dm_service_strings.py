import glob, re, os
paths = []
for pat in [
    '/System/Library/PrivateFrameworks/DiskManagement.framework/Versions/A/DiskManagement',
    '/System/Library/PrivateFrameworks/DiskManagement.framework/DiskManagement',
    '/usr/libexec/diskmanagementd',
    '/usr/libexec/diskarbitrationd',
    '/System/Library/PrivateFrameworks/DiskArbitration.framework/Versions/A/DiskArbitration',
    '/System/Library/PrivateFrameworks/DiskArbitration.framework/DiskArbitration',
]:
    paths += glob.glob(pat)
print('paths', paths, flush=True)
for p in paths:
    try:
        b=open(p,'rb').read()
    except Exception as e:
        print('ERR', p, e); continue
    ss=sorted(set(x.decode('ascii','ignore') for x in re.findall(rb'[ -~]{6,}',b)))
    hits=[s for s in ss if ('diskmanagement' in s.lower() or 'diskarbitration' in s.lower() or 'diskmanagement.framework' in s.lower()) and 'com.apple' in s.lower()]
    print('\n###',p,'hits',len(hits))
    for s in hits[:80]: print(s[:500])
    hits2=[s for s in ss if any(k in s for k in ['Server not available','XPC_SERVICE','bootstrap_look_up','bootstrap_check_in','mach service','mach_service','xpc_service'])]
    print('### generic',len(hits2))
    for s in hits2[:40]: print(s[:400])
