import torch, json, subprocess, numpy as np
from transformers import Wav2Vec2ForCTC, AutoProcessor
p=AutoProcessor.from_pretrained("facebook/mms-1b-all"); m=Wav2Vec2ForCTC.from_pretrained("facebook/mms-1b-all"); p.tokenizer.set_target_lang("pan"); m.load_adapter("pan")
tl=json.load(open('web/timeline.json'))
a=np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i','Hazri-promo-pa.mp4','-ac','1','-ar','16000','-f','f32le','-']),np.float32)
for l in tl['lines']:
    seg=a[int((l['s']-0.1)*16000):int((l['e']+0.2)*16000)]
    with torch.no_grad(): ids=m(**p(seg,sampling_rate=16000,return_tensors="pt")).logits.argmax(-1)[0]
    print(l['k'],'|',l['text'],'\n   heard:',p.decode(ids),flush=True)
