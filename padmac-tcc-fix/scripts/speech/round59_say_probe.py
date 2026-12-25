import os, subprocess, time
out='/private/tmp/r59_say_probe.aiff'
try: os.unlink(out)
except FileNotFoundError: pass
env=os.environ.copy()
env['DYLD_PRINT_LIBRARIES']='1'
env['OS_ACTIVITY_DT_MODE']='YES'
t0=time.time()
p=subprocess.Popen(['/usr/bin/say','-o',out,'hello round 59'],stdout=subprocess.PIPE,stderr=subprocess.PIPE,env=env)
try:
    so,se=p.communicate(timeout=8)
    print('say_rc',p.returncode,'elapsed',round(time.time()-t0,2),flush=True)
except subprocess.TimeoutExpired:
    p.kill(); so,se=p.communicate()
    print('say_timeout_killed elapsed',round(time.time()-t0,2),flush=True)
print('stdout_len',len(so),'stderr_len',len(se),flush=True)
text=se.decode('utf-8','replace')
for line in text.splitlines():
    if any(k.lower() in line.lower() for k in ['MacinTalk','SpeechSynthesizer','Speech','Error','error','fail','Fail','Timed','hang']):
        print(line[:400],flush=True)
print('has_MacinTalk', 'MacinTalk' in text, flush=True)
if os.path.exists(out): print('aiif_size',os.path.getsize(out),flush=True)
else: print('no_output_file',flush=True)
