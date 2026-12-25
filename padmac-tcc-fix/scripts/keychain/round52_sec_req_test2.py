import ctypes
cf = ctypes.CDLL('/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation')
sec = ctypes.CDLL('/System/Library/Frameworks/Security.framework/Security')
cf.CFStringCreateWithCString.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_uint32]
cf.CFStringCreateWithCString.restype = ctypes.c_void_p
cf.CFStringGetLength.argtypes = [ctypes.c_void_p]; cf.CFStringGetLength.restype = ctypes.c_long
cf.CFStringGetCString.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_long, ctypes.c_uint32]; cf.CFStringGetCString.restype = ctypes.c_bool
cf.CFErrorCopyDescription.argtypes = [ctypes.c_void_p]; cf.CFErrorCopyDescription.restype = ctypes.c_void_p
cf.CFRelease.argtypes = [ctypes.c_void_p]
sec.SecRequirementCreateWithString.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.POINTER(ctypes.c_void_p)]
sec.SecRequirementCreateWithString.restype = ctypes.c_int32
sec.SecRequirementCreateWithStringAndErrors.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_void_p)]
sec.SecRequirementCreateWithStringAndErrors.restype = ctypes.c_int32

def sdesc(ds):
    if not ds: return ''
    ln = cf.CFStringGetLength(ds); b = ctypes.create_string_buffer(max(64, ln*4+8))
    ok = cf.CFStringGetCString(ds, b, len(b), 0x08000100)
    return b.value.decode('utf-8','replace') if ok else '<convert fail>'

def edesc(e):
    if not e: return ''
    try:
        ds = cf.CFErrorCopyDescription(e)
        if not ds: return '<no description>'
        s = sdesc(ds); cf.CFRelease(ds); return s
    except Exception as ex: return '<desc err %r>' % (ex,)

strings = [
 'anchor apple',
 'anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.9]',
 'anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.1] exists and certificate leaf[field.1.2.840.113635.100.6.1.25.1] exists',
 'anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.1] exists and (certificate leaf[field.1.2.840.113635.100.6.1.25.1] exists or certificate leaf[field.1.2.840.113635.100.6.1.25.2] exists)',
 'anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] and certificate leaf[field.1.2.840.113635.100.6.1.13] or anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.1] and certificate leaf[field.1.2.840.113635.100.6.1.12] or anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.1] and certificate leaf[field.1.2.840.113635.100.6.1.7]',
]
for i, s in enumerate(strings):
    cfstr = cf.CFStringCreateWithCString(None, s.encode('utf-8'), 0x08000100)
    ln = cf.CFStringGetLength(cfstr) if cfstr else -1
    req = ctypes.c_void_p(); err = ctypes.c_void_p()
    st = sec.SecRequirementCreateWithString(cfstr, 0, ctypes.byref(req))
    print(i+1, 'len', ln, 'create_with_string status', st, 'req', hex(req.value or 0), flush=True)
    if req.value: cf.CFRelease(req.value)
    req2 = ctypes.c_void_p(); err2 = ctypes.c_void_p()
    st2 = sec.SecRequirementCreateWithStringAndErrors(cfstr, 0, ctypes.byref(err2), ctypes.byref(req2))
    print('   AndErrors status', st2, 'req', hex(req2.value or 0), 'errdesc', edesc(err2.value), flush=True)
    if req2.value: cf.CFRelease(req2.value)
    if err2.value: cf.CFRelease(err2.value)
    cf.CFRelease(cfstr)
print('DONE')
