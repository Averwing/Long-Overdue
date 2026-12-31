import sys; sys.path[:0]=['.','/home/claude/Long-Overdue/tools']
import numpy as np, soundfile as sf, re
from lines import L
from kokoro_onnx import Kokoro
def f0env(x,r):
    n=int(r*.04);h=n//2;f=[];e=[]
    for i in range(0,len(x)-n,h):
        w=x[i:i+n]-x[i:i+n].mean(); e.append(np.sqrt((w**2).mean())); p=np.nan
        if e[-1]>.02:
            a=np.correlate(w,w,"full")[n-1:]; lo,hi=int(r/400),int(r/70); k=lo+a[lo:hi].argmax()
            if a[k]>.5*a[0]: p=12*np.log2(r/k)
        f.append(p)
    return np.array(f),np.array(e)
def m(x,r):
    x=x/np.abs(x).max()*.9
    f,e=f0env(x,r); v=f[~np.isnan(f)]; med=np.median(v); v=v[abs(v-med)<10]   # drop octave slips
    db=20*np.log10(e[e>.02]); 
    # syllable-ish peaks: spread of gaps between them
    s=np.convolve(e,np.ones(5)/5,'same'); pk=[i for i in range(2,len(s)-2) if s[i]==s[i-2:i+3].max() and s[i]>.04]
    g=np.diff(pk)*.02; g=g[g<1]
    return np.std(v), np.std(db), np.std(g)/np.mean(g)
if __name__=='__main__':
    V={r[0]:(r[1],r[2]) for r in L}
    src=open('sample.py').read()+open('s2.py').read()
    k=Kokoro('model/kokoro-v1.0.onnx','model/voices-v1.0.bin')
    words={a:(int(b),c) for a,b,c in re.findall(r'\("(\w+)",(\d+),"([^"]+)"\)',src)}
    print('book: pitch, volume, rhythm (old | new)')
    for n,(i,w) in words.items():
        vo,sp=V[i]; st=sum(k.get_voice_style(q) for q in vo.split('+'))/len(vo.split('+'))
        x,r=k.create(w,voice=st,speed=sp,lang='en-gb' if vo[0]=='b' else 'en-us')
        y,ry=sf.read(f'cmp/{n}.wav',dtype='float32')
        print(n,np.round(m(np.array(x,dtype='float32'),r),2),'|',np.round(m(y,ry),2),flush=True)
    names=dict(zip([int(q) for q in re.findall(r'id = (\d+)',open('/home/claude/Long-Overdue/Data.lua').read())],re.findall(r'\{ "([^"]+)", "',open('/home/claude/Long-Overdue/Mascots.lua').read())))
    out=[]
    for r in L:
        q=[m(*sf.read(f'/home/claude/Long-Overdue/Sounds/{r[0]}_{t}.ogg',dtype='float32')) for t in ('1','2','done','shelf')]
        out.append((round(float(np.mean([a[0] for a in q])),2),names.get(r[0])))
    print('current, flattest first',sorted(out,key=lambda a:a[0]))
