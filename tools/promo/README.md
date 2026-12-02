# tools/promo: the Instagram promo video

Builds `docs/marketing/promo-video-01.md` as a 1080 x 1920, 30 fps H.264/AAC
MP4 of about 58 s. The MP4 is not kept in git (it is 15 MB).

## How it is made

1. **Screens:** `shots.js` renders the *current* designs from `design/html/`
   at 3x with Playwright. Design 111's fourth row (the *Saint-Soldier* cover)
   is hidden in `web/video.html`, because that picture shows a face.
2. **Voice:** Meta's MMS Punjabi TTS (`facebook/mms-tts-pan`, CC-BY-NC 4.0)
   from Hugging Face. `takes.py` makes 12 takes of each line in `cands.json`
   (two speaking rates x six seeds, plus alternative wordings), transcribes
   each with MMS speech recognition (`facebook/mms-1b-all`, adapter `pan`),
   and keeps the take that transcribes closest to the text. Set
   `HF_HUB_DISABLE_XET=1` where the Xet host is blocked.
3. **Timeline:** each line's start is the previous end plus a fixed gap.
   Scenes are placed from the line times, so a new voice re-times the video.
4. **Pictures:** `web/video.html` has `init(timeline)` and `render(t)`.
   `frames.js` steps `t` at 30 fps and pipes screenshots to ffmpeg.
5. **Sound:** `mix.py` lays out the voice lines and a ticking clock. ffmpeg
   then adds `assets/audio/naam-simran.m4a` from 0:30 (fade in at 0:05,
   ducked under the voice), sets a fixed gain to -14 LUFS (not one-pass
   `loudnorm`, which raises the pauses) and applies a limiter.
6. **Check:** `asr_final.py` transcribes the finished MP4 line by line.

## Using a human voice instead

Record each line of `lines.json` as `vo/NN.wav` (any rate; `mix.py`
resamples), skip `takes.py`, and run the remaining steps. The timeline
follows the new lengths.

## Licence note

MMS-TTS is licensed CC-BY-NC 4.0 (non-commercial). Hazri is free, with no
ads and no purchases, but a paid ad is promotion. If that is a concern, use
a human recording, which is better for devotional content anyway.
