import torch, json, glob, scipy.io.wavfile as w, numpy as np
from transformers import Wav2Vec2ForCTC, AutoProcessor
p=AutoProcessor.from_pretrained("facebook/mms-1b-all"); m=Wav2Vec2ForCTC.from_pretrained("facebook/mms-1b-all")
p.tokenizer.set_target_lang("pan"); m.load_adapter("pan")
lines=json.load(open('lines.json'))
for f in sorted(glob.glob('vo/*.wav')):
    k=f.split('/')[-1][:-4]
    if k not in lines: continue
    sr,a=w.read(f); a=a.astype(np.float32)
    with torch.no_grad(): ids=m(**p(a,sampling_rate=16000,return_tensors="pt")).logits.argmax(-1)[0]
    print(k,"| SAID:",lines[k],"\n   | HEARD:",p.decode(ids),flush=True)
