import numpy as np, subprocess, wave, glob, os, sys
from scipy import signal
OUT=sys.argv[1]
SR=44100
b,a=signal.butter(2,80/(SR/2),'high')
for f in sorted(glob.glob('clips/*.raw.wav')):
    name=os.path.basename(f)[:-8]
    x=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-f','f32le','-'],capture_output=True).stdout,np.float32).astype(np.float64)
    x=signal.lfilter(b,a,x)
    env=np.sqrt(np.convolve(x**2,np.ones(441)/441,'same'))
    on=np.nonzero(env>env.max()*0.02)[0]
    x=x[max(0,on[0]-int(0.03*SR)):min(len(x),on[-1]+int(0.12*SR))]
    ir=np.zeros(int(0.35*SR)); ir[0]=1
    for d,g in ((0.05,0.06),(0.12,0.04),(0.22,0.02)): ir[int(d*SR)]=g
    x=np.convolve(x,ir)[:len(x)+int(0.2*SR)]
    x=x/np.abs(x).max()*0.9
    fo=int(0.05*SR); x[-fo:]*=np.linspace(1,0,fo); x[:64]*=np.linspace(0,1,64)
    with wave.open(os.path.join(OUT,name+'.wav'),'wb') as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype(np.int16).tobytes())
    print(name, round(len(x)/SR,2))
