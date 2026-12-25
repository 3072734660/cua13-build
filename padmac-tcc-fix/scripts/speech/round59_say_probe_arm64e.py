import os, subprocess, time, re
out='/private/tmp/r59_say_arm64e.aiff'
log='/private/tmp/r59_say_arm64e_stderr.txt'
try: os.unlink(out)
except FileNotFoundError: pass
env=os.environ.copy()
env['DYLD_PRINT_LIBRARIES']='1'
env['OS_ACTIVITY_DT_MODE']='YES'
cmd=['/usr/bin/arch','-arm64e','/usr/bin/say','-o',out,'hello round 59']
t0=time.time()
try:
    p=subprocess.run(cmd,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=8,env=env)
    rc=p.returncode; so=p.stdout; se=p.stderr
    print('say_rc',rc,'elapsed',round(time.time()-t0,2),flush=True)
except subprocess.TimeoutExpired as e:
    so=e.stdout or b''; se=e.stderr or b''
    print('say_timeout elapsed',round(time.time()-t0,2),flush=True)
open(log,'wb').write(se)
print('stdout_len',len(so),'stderr_len',len(se),flush=True)
text=se.decode('utf-8','replace')
for pat in ['missing compatible architecture','code signature','code signing','not valid for use in process','MacinTalk','AXSpeechImplementation','Unable to speak','No speech service','AudioComponentRegistrar']:
    hits=[l for l in text.splitlines() if pat.lower() in l.lower()]
    print('PAT',pat,'hits',len(hits),flush=True)
    if hits: print(hits[0][:900],flush=True)
print('has_MacinTalk', 'MacinTalk' in text, flush=True)
if os.path.exists(out): print('aiff_size',os.path.getsize(out),flush=True)
else: print('no_output_file',flush=True)
