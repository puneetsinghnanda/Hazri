import torch, json, numpy as np, scipy.io.wavfile as w, unicodedata, difflib
from transformers import VitsModel, AutoTokenizer, Wav2Vec2ForCTC, AutoProcessor
tm=VitsModel.from_pretrained("facebook/mms-tts-pan"); tt=AutoTokenizer.from_pretrained("facebook/mms-tts-pan")
tm.noise_scale=0.5; tm.noise_scale_duration=0.6
ap=AutoProcessor.from_pretrained("facebook/mms-1b-all"); am=Wav2Vec2ForCTC.from_pretrained("facebook/mms-1b-all"); ap.tokenizer.set_target_lang("pan"); am.load_adapter("pan")
def norm(s): s=unicodedata.normalize('NFD',s); return ''.join(c for c in s if c.isalpha() or unicodedata.category(c).startswith('M'))
C=json.load(open('cands.json')); best={}
for k,(target_alts) in C.items():
  res=[]
  for txt in target_alts:
    for rate in (0.85,0.92):
      for seed in range(6):
        tm.config.speaking_rate=rate; torch.manual_seed(seed)
        with torch.no_grad(): a=tm(**tt(txt,return_tensors="pt")).waveform[0].numpy()
        with torch.no_grad(): heard=ap.decode(am(**ap(a,sampling_rate=16000,return_tensors="pt")).logits.argmax(-1)[0])
        sc=difflib.SequenceMatcher(None,norm(txt),norm(heard)).ratio(); res.append((sc,txt,rate,seed,heard,a))
  res.sort(key=lambda r:-r[0]); sc,txt,rate,seed,heard,a=res[0]
  w.write(f"vo/{k}.wav",16000,a); best[k]=dict(text=txt,rate=rate,seed=seed,score=round(sc,3),heard=heard)
  print(k,round(sc,3),txt,"| HEARD:",heard,"| top3:",[(round(r[0],3),r[1][:20],r[2],r[3]) for r in res[:3]],flush=True)
json.dump(best,open('best.json','w'),ensure_ascii=False,indent=1)
