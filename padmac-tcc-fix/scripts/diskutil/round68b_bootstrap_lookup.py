import ctypes
libsys=ctypes.CDLL('/usr/lib/libSystem.B.dylib')
libkern=ctypes.CDLL('/usr/lib/system/libsystem_kernel.dylib')
task_self = ctypes.c_uint.in_dll(libsys, 'mach_task_self_').value
print('mach_task_self_',task_self,flush=True)
bp=ctypes.c_uint(0)
ks=ctypes.c_int(0)
try:
    f=libkern.task_get_special_port
    f.argtypes=[ctypes.c_uint, ctypes.c_int, ctypes.POINTER(ctypes.c_uint)]
    f.restype=ctypes.c_int
    ks=f(task_self, 4, ctypes.byref(bp))
    print('task_get_special_port(bootstrap=4) kr=',ks,'bp=',bp.value,flush=True)
except Exception as e:
    print('task_get_special_port error',repr(e),flush=True)
if bp.value == 0:
    try:
        g=libsys.task_get_special_port
        g.argtypes=[ctypes.c_uint, ctypes.c_int, ctypes.POINTER(ctypes.c_uint)]
        g.restype=ctypes.c_int
        ks=g(task_self,4,ctypes.byref(bp)); print('libsys task_get_special_port kr=',ks,'bp=',bp.value,flush=True)
    except Exception as e: print('libsys special port error',repr(e),flush=True)
fn=None
for path in ['/usr/lib/system/liblaunch.dylib','/usr/lib/libSystem.B.dylib','/usr/lib/system/libxpc.dylib']:
    try:
        lib=ctypes.CDLL(path)
        if hasattr(lib,'bootstrap_look_up'):
            fn=lib.bootstrap_look_up; print('bootstrap_look_up in',path,flush=True); break
        else: print('no bootstrap_look_up in',path,flush=True)
    except Exception as e: print('load err',path,repr(e),flush=True)
if fn is None: raise SystemExit(2)
fn.argtypes=[ctypes.c_uint, ctypes.c_char_p, ctypes.POINTER(ctypes.c_uint)]; fn.restype=ctypes.c_int
for name in [b'com.apple.system.opendirectoryd.libinfo', b'com.apple.diskmanagementd', b'com.apple.audio.AudioComponentRegistrar', b'com.apple.metadata.mds.xpcs']:
    port=ctypes.c_uint(0)
    kr=fn(bp.value, name, ctypes.byref(port))
    print(name.decode(),'lookup kr=',kr,'port=',port.value,flush=True)
