import sys,json; sys.path[:0]=['/home/claude/voice','/home/claude/Long-Overdue/tools']
from pocket import *; from meas import m
from lines import L; from kokoro_onnx import Kokoro
os.chdir('/home/claude/voice'); J='res.json'; res=json.load(open(J)) if os.path.exists(J) else {}
k=Kokoro('model/kokoro-v1.0.onnx','model/voices-v1.0.bin')
for r in L:
    R=None
    for t,w in zip(('1','2','done','shelf'),r[3:7]):
        key=f'{r[0]}_{t}'
        if res.get(key,{}).get('w')==w: continue
        if R is None: R=ref([f'ref/{r[0]}_{q}.ogg' for q in ('1','2','done')])
        fish=r[0]==215822
        s,x,sr,said,l=take(R,w,n=3)
        if said<.93 and not fish:
            b=take(R,w,n=4,seed=10)
            if b[0]>s: s,x,sr,said,l=b
        sf.write(f'new/{key}.wav',x,sr)
        vo=r[1]; st=sum(k.get_voice_style(q) for q in vo.split('+'))/len(vo.split('+'))
        y,yr=k.create(w,voice=st,speed=r[2],lang='en-gb' if vo[0]=='b' else 'en-us'); y=np.array(y,dtype='float32'); sf.write(f'kok/{key}.wav',y,yr)
        res[key]=dict(w=w,said=round(said,2),heard=hear(x,sr),new=[float(v) for v in m(x,sr)],old=[float(v) for v in m(y,yr)],len=len(x)/sr,oldlen=len(y)/yr)
        json.dump(res,open(J,'w'),indent=1); print(key,round(said,2),flush=True)
print('ALL DONE')
