import ctypes
lib=ctypes.CDLL('/usr/lib/libSystem.B.dylib')
fn=lib._dyld_get_image_header
fn.restype=ctypes.c_void_p
fn.argtypes=[ctypes.c_uint32]
p=fn(0)
a=ctypes.cast(p, ctypes.POINTER(ctypes.c_uint32))
print('self magic=%08x cputype=%08x cpusubtype=%08x' % (a[0],a[1],a[2]), flush=True)
