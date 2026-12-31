"""take(ref wavs, words) -> best of several Pocket TTS takes: words must come out right, liveliest wins."""
import sherpa_onnx as so, soundfile as sf, numpy as np, subprocess, re, tempfile, os, difflib
M="/home/claude/voice/model/sherpa-onnx-pocket-tts-2026-01-26/"
W="/home/claude/voice/model/sherpa-onnx-whisper-base.en/base.en-"
tts=so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(pocket=so.OfflineTtsPocketModelConfig(
  lm_flow=M+"lm_flow.onnx",lm_main=M+"lm_main.onnx",encoder=M+"encoder.onnx",decoder=M+"decoder.onnx",
  text_conditioner=M+"text_conditioner.onnx",vocab_json=M+"vocab.json",token_scores_json=M+"token_scores.json"),num_threads=2)))
asr=so.OfflineRecognizer.from_whisper(encoder=W+"encoder.onnx",decoder=W+"decoder.onnx",tokens=W+"tokens.txt",num_threads=2)
def norm(t): return re.sub(r"[^a-z ]","",t.lower().replace("-"," ")).split()
def hear(x,r):
    s=asr.create_stream(); s.accept_waveform(r,x); asr.decode_stream(s); return s.result.text
def lively(x,r):
    n=int(r*.04); f0=[]
    for i in range(0,len(x)-n,n//2):
        w=x[i:i+n]-x[i:i+n].mean()
        if np.sqrt((w**2).mean())<.02: continue
        a=np.correlate(w,w,"full")[n-1:]; lo,hi=int(r/400),int(r/70)
        k=lo+a[lo:hi].argmax()
        if a[k]>.5*a[0]: f0.append(12*np.log2(r/k))
    return float(np.std(f0)) if len(f0)>5 else 0
def ref(files):
    parts=[]
    for f in files:
        x,r=sf.read(f,dtype="float32"); parts+= [x,np.zeros(int(r*.25),"float32")]
    x=np.concatenate(parts); t=tempfile.mktemp(".wav"); sf.write(t,x,r)
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",t,"-ar","24000",t+"2.wav"],check=True)
    return sf.read(t+"2.wav",dtype="float32")
def take(R,words,n=6,temp=.8,seed=0):
    best=None
    for i in range(n):
        g=so.GenerationConfig(); g.reference_audio=R[0]; g.reference_sample_rate=R[1]; g.num_steps=5
        g.extra={"temperature":str(temp),"seed":str(seed+i+1)}
        a=tts.generate(words,g); x=np.array(a.samples,dtype="float32")
        said=difflib.SequenceMatcher(None,norm(words),norm(hear(x,a.sample_rate))).ratio()
        l=lively(x,a.sample_rate); score=(round(said,1)*10)+min(l,6)/6
        if best is None or score>best[0]: best=(score,x,a.sample_rate,said,l)
    return best
