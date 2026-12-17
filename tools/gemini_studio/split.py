import numpy as np, subprocess, sys, wave
def load(f):
    raw=subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar','44100','-f','f32le','-'],capture_output=True).stdout
    return np.frombuffer(raw,np.float32).astype(np.float64)
def segments(x, min_gap=0.55, thr_db=-38):
    sr=44100; win=int(0.02*sr)
    env=np.sqrt(np.convolve(x**2,np.ones(win)/win,'same'))
    db=20*np.log10(env/(env.max()+1e-9)+1e-9)
    on=db>thr_db
    segs=[];i=0;n=len(x)
    idx=np.nonzero(on)[0]
    if not len(idx): return []
    start=idx[0]; last=idx[0]
    for j in idx[1:]:
        if j-last>min_gap*sr:
            segs.append((start,last)); start=j
        last=j
    segs.append((start,last))
    return [(a/sr,b/sr) for a,b in segs if (b-a)/sr>0.25]
if __name__=='__main__':
    x=load(sys.argv[1]); g=float(sys.argv[2]) if len(sys.argv)>2 else 0.55
    s=segments(x,g)
    print(len(s)); print([(round(a,2),round(b-a,2)) for a,b in s])
