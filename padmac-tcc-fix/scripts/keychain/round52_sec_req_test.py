import ctypes, sys
cf = ctypes.CDLL('/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation')
sec = ctypes.CDLL('/System/Library/Frameworks/Security.framework/Security')
cf.CFStringCreateWithCString.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_uint32]
cf.CFStringCreateWithCString.restype = ctypes.c_void_p
cf.CFStringGetLength.argtypes = [ctypes.c_void_p]; cf.CFStringGetLength.restype = ctypes.c_long
cf.CFStringGetCString.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_long, ctypes.c_uint32]
cf.CFStringGetCString.restype = ctypes.c_bool
cf.CFRelease.argtypes = [ctypes.c_void_p]
sec.SecRequirementCreateWithString.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_void_p)]
sec.SecRequirementCreateWithString.restype = ctypes.c_int32
try:
    cf.CFErrorCopyDescription.argtypes = [ctypes.c_void_p]; cf.CFErrorCopyDescription.restype = ctypes.c_void_p
except Exception:
    pass
try:
    sec.SecRequirementCreateWithString.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_void_p)]
except Exception:
    pass

def desc(e):
    if not e: return ''
    try:
        ds = cf.CFErrorCopyDescription(e)
        if not ds: return '<no CFError description>'
        ln = cf.CFStringGetLength(ds); b = ctypes.create_string_buffer(max(16, ln*4+4))
        ok = cf.CFStringGetCString(ds, b, len(b), 0x08000100)
        cf.CFRelease(ds)
        return b.value.decode('utf-8','replace') if ok else '<convert failed>'
    except Exception as ex: return '<desc err %r>' % (ex,)

strings = [
 'anchor apple',
 'anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.9]',
 'anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.1] exists and certificate leaf[field.1.2.840.113635.100.6.1.25.1] exists',
 'anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.1] exists and (certificate leaf[field.1.2.840.113635.100.6.1.25.1] exists or certificate leaf[field.1.2.840.113635.100.6.1.25.2] exists)',
 'anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] and certificate leaf[field.1.2.840.113635.100.6.1.13] or anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.1] and certificate leaf[field.1.2.840.113635.100.6.1.12] or anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.1] and certificate leaf[field.1.2.840.113635.100.6.1.7]',
]
for i, s in enumerate(strings):
    print('---', i+1, 'creating CFString', flush=True)
    cfstr = cf.CFStringCreateWithCString(None, s.encode('utf-8'), 0x08000100)
    print('  cfstr', hex(cfstr or 0), flush=True)
    req = ctypes.c_void_p(); err = ctypes.c_void_p()
    st = sec.SecRequirementCreateWithString(cfstr, 0, ctypes.byref(req), ctypes.byref(err))
    print('  status', st, hex(st & 0xffffffff), 'req', hex(req.value or 0), 'err', hex(err.value or 0), flush=True)
    if err.value: print('  errdesc', desc(err.value), flush=True)
    if req.value: cf.CFRelease(req.value)
    if err.value: cf.CFRelease(err.value)
    cf.CFRelease(cfstr)
print('DONE', flush=True)
