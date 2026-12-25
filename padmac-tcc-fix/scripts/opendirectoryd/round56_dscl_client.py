import subprocess, time, sys
t0=time.time()
try:
    p=subprocess.run(['/usr/bin/dscl','.','-list','/Users'],capture_output=True,timeout=8)
    print('dscl_rc',p.returncode,'elapsed',round(time.time()-t0,2),flush=True)
    print('stdout_len',len(p.stdout),'stderr_len',len(p.stderr),flush=True)
    sys.stdout.write(p.stdout.decode('utf-8','replace')[:2000])
    if p.stderr: print('STDERR:',p.stderr.decode('utf-8','replace')[:1000],flush=True)
except subprocess.TimeoutExpired:
    print('DSCL_TIMEOUT after',round(time.time()-t0,2),'sec',flush=True)
