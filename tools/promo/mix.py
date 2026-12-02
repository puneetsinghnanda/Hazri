import json, subprocess, numpy as np, scipy.io.wavfile as w
tl=json.load(open('web/timeline.json')); SR=48000; N=int((tl['end'])*SR)
def load(f):
    raw=subprocess.check_output(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-f','f32le','-'])
    return np.frombuffer(raw,np.float32).copy()
vo=np.zeros(N,np.float32)
for l in tl['lines']:
    a=load(f"vo/{l['k']}.wav"); a/=max(1e-6,np.abs(a).max()); s=int(l['s']*SR); vo[s:s+len(a)]+=a[:N-s]*0.8
# ticking clock during scene A, accelerating
tick=np.zeros(N,np.float32); bstart=tl['lines'][1]['s']-0.5
t=0.25; gap=0.5
while t<bstart-0.2:
    n=int(0.03*SR); env=np.exp(-np.linspace(0,9,n)); s=int(t*SR)
    tick[s:s+n]+=(np.sin(2*np.pi*2400*np.arange(n)/SR)*0.6+np.random.randn(n)*0.4)*env*0.25
    t+=gap; gap=max(0.17,gap*0.93)
w.write('vo_track.wav',SR,vo); w.write('tick.wav',SR,tick)
print('ok',N/SR,'B at',bstart)
