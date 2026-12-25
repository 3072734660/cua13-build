import ctypes, sys
libsys=ctypes.CDLL('/usr/lib/libSystem.B.dylib')
try:
    task_self = ctypes.c_uint.in_dll(libsys, 'mach_task_self_').value
except Exception as e:
    print('mach_task_self_ error',repr(e)); sys.exit(1)
print('mach_task_self_',task_self,flush=True)
libsys.task_get_bootstrap_port.argtypes=[ctypes.c_uint, ctypes.POINTER(ctypes.c_uint)]
libsys.task_get_bootstrap_port.restype=ctypes.c_int
bp=ctypes.c_uint(0)
kr=libsys.task_get_bootstrap_port(task_self, ctypes.byref(bp))
print('task_get_bootstrap_port kr',kr,'bp',bp.value,flush=True)
liblaunch=ctypes.CDLL('/usr/lib/system/liblaunch.dylib')
fn=liblaunch.bootstrap_look_up
fn.argtypes=[ctypes.c_uint, ctypes.c_char_p, ctypes.POINTER(ctypes.c_uint)]
fn.restype=ctypes.c_int
for name in [b'com.apple.system.opendirectoryd.libinfo', b'com.apple.diskmanagementd', b'com.apple.audio.AudioComponentRegistrar', b'com.apple.metadata.mds.xpcs']:
    port=ctypes.c_uint(0)
    kr=fn(bp.value, name, ctypes.byref(port))
    print(name.decode(),'lookup kr=',kr,'port=',port.value,flush=True)
