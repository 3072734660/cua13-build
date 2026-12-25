import ctypes, traceback
p = '/System/Library/Frameworks/Security.framework/Versions/A/PlugIns/csparser.bundle/Contents/MacOS/csparser'
print('trying dlopen', p, flush=True)
try:
    lib = ctypes.CDLL(p)
    print('DLOPEN_OK', lib, flush=True)
except Exception as e:
    print('DLOPEN_ERROR', type(e).__name__, str(e), flush=True)
