import torch, json, sys, scipy.io.wavfile as w, numpy as np
from transformers import VitsModel, AutoTokenizer
m=VitsModel.from_pretrained("facebook/mms-tts-pan"); t=AutoTokenizer.from_pretrained("facebook/mms-tts-pan")
m.config.speaking_rate=float(sys.argv[1]) if len(sys.argv)>1 else 0.9
m.noise_scale=0.5; m.noise_scale_duration=0.6
lines=json.load(open('lines.json'))
out={}
for k,s in lines.items():
    torch.manual_seed(7)
    with torch.no_grad(): o=m(**t(s,return_tensors="pt")).waveform[0].numpy()
    w.write(f"vo/{k}.wav",16000,o); out[k]=len(o)/16000
print(json.dumps(out,indent=0))
