# Turns the recordings into the add-on's sounds and Voices.lua. The livelier voice of the two is kept per book.
import sys,json,subprocess,os,numpy as np; sys.path.insert(0,'/home/claude/Long-Overdue/tools')
from lines import L; import soundfile as sf
os.chdir('/home/claude/voice'); r=json.load(open('res.json')); root='/home/claude/Long-Overdue'
q=lambda s:'"'+s.replace('\\','\\\\').replace('"','\\"')+'"'
out=["local _, ns = ...","","-- Made by tools/recording/build.py. What each book says, with the length of each recording in seconds.","ns.voices = {"]
kept=[]
for b in L:
    K=[r[f'{b[0]}_{t}'] for t in ('1','2','done','shelf')]
    n,o=(np.mean([k[e][0] for k in K]) for e in ('new','old'))
    d='kok' if o>n+.3 else 'new'
    if d=='kok': kept.append(b[0])
    row=[]
    for t,w in zip(('1','2','done','shelf'),b[3:7]):
        assert r[f'{b[0]}_{t}']['w']==w
        p=f'{root}/Sounds/{b[0]}_{t}.ogg'
        x,sr=sf.read(f'{d}/{b[0]}_{t}.wav',dtype='float32'); loud=np.nonzero(abs(x)>.004)[0]
        x=x[max(0,loud[0]-int(.05*sr)):loud[-1]+int(.12*sr)]; sf.write('/tmp/t.wav',x,sr)
        subprocess.run(['ffmpeg','-nostdin','-y','-loglevel','error','-i','/tmp/t.wav','-af','loudnorm=I=-16:TP=-1.5','-ar','44100','-ac','1','-c:a','libvorbis','-q:a','3',p],check=True)
        row.append(f'{{ {q(w)}, {sf.info(p).duration:.1f} }}')
    out+=[f'\t[{b[0]}] = {{',f'\t\tnear = {{ {row[0]}, {row[1]} }},',f'\t\tdone = {row[2]},',f'\t\tshelf = {row[3]},','\t},']
open(root+'/Voices.lua','w').write('\n'.join(out+['}'])+'\n'); print('current voice kept for',kept)
