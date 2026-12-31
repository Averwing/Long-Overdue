"""Makes the book voices and Voices.lua from lines.py.
Uses Kokoro (Apache 2.0) through kokoro-onnx.  python tools/voices.py <model folder> [new]
With "new", only recordings that don't exist yet are made."""
import os, subprocess, sys, tempfile
import soundfile as sf
from kokoro_onnx import Kokoro
sys.path.insert(0, os.path.dirname(__file__))
from lines import L
from shelf import SHELF

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
m = os.path.abspath(sys.argv[1]) + "/"
# A voice written "a+b" is an even mix of two.
tts = Kokoro(m + "kokoro-v1.0.onnx", m + "voices-v1.0.bin")
def style(voice):
    return sum(tts.get_voice_style(v) for v in voice.split("+")) / len(voice.split("+"))
tmp = tempfile.mkdtemp()

def quote(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'

out = ["local _, ns = ...", "",
       "-- Made by tools/voices.py. What each book says, with the length of each recording in seconds.",
       "ns.voices = {"]
for item, voice, speed, near1, near2, done in L:
    row = []
    for tag, words in (("1", near1), ("2", near2), ("done", done), ("shelf", SHELF[item])):
        path = f"{root}/Sounds/{item}_{tag}.ogg"
        if sys.argv[2:] != ["new"] or not os.path.exists(path):
            samples, rate = tts.create(words, voice=style(voice), speed=speed, lang="en-gb" if voice[0] == "b" else "en-us")
            sf.write(tmp + "/t.wav", samples, rate)
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp + "/t.wav", "-af", "loudnorm=I=-16:TP=-1.5",
                            "-ar", "44100", "-ac", "1", "-c:a", "libvorbis", "-q:a", "3", path], check=True)
        row.append((words, sf.info(path).duration))
    out.append(f"\t[{item}] = {{")
    out.append("\t\tnear = { " + ", ".join(f"{{ {quote(w)}, {d:.1f} }}" for w, d in row[:2]) + " },")
    out.append(f"\t\tdone = {{ {quote(row[2][0])}, {row[2][1]:.1f} }},")
    out.append(f"\t\tshelf = {{ {quote(row[3][0])}, {row[3][1]:.1f} }},")
    out.append("\t},")
    print(item, voice, flush=True)
out.append("}")
open(root + "/Voices.lua", "w").write("\n".join(out) + "\n")
