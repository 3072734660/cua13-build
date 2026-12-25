import os, subprocess, time
for voice in ['Fred','Albert']:
    out='/private/tmp/r60_say_%s.aiff' % voice
    try: os.unlink(out)
    except FileNotFoundError: pass
    env=os.environ.copy()
    env['DYLD_PRINT_LIBRARIES']='1'
    env['OS_ACTIVITY_DT_MODE']='YES'
    t0=time.time()
    cmd=['/usr/bin/say','-v',voice,'-o',out,'hello round 60']
    try:
        p=subprocess.run(cmd,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=8,env=env)
        rc=p.returncode; se=p.stderr; timed=False
        print(voice,'DONE rc',rc,'elapsed',round(time.time()-t0,2),'stderr',len(se),flush=True)
    except subprocess.TimeoutExpired as e:
        se=e.stderr or b''; timed=True
        print(voice,'TIMEOUT elapsed',round(time.time()-t0,2),'stderr',len(se),flush=True)
    open('/private/tmp/r60_say_%s_stderr.txt' % voice,'wb').write(se)
    text=se.decode('utf-8','replace')
    print(voice,'has_MacinTalk', 'MacinTalk' in text,'missing_arch',text.count('missing compatible architecture'),'no_service',text.count('No speech service'),flush=True)
    if os.path.exists(out): print(voice,'aiff_size',os.path.getsize(out),flush=True)
    else: print(voice,'no_output',flush=True)
