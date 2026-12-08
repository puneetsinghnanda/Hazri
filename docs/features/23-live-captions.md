# 23 · Live captions

Asked for by the owner on 2026-12-08 ("captions as and when the voice
speaks", "I will choose the design of the captions from the Admin panel, I
will be able to correct the timings, once I click done the backend will
transmit two files to the app, audio and captions, and the app plays it with
captions"). It extends `21-live-audio.md`: a live group's uploaded recording
can now carry timed words, written and timed on the admin website and shown on
the live page in step with the voice. Schema and API: `ARCHITECTURE.md`
§5.14a and §6.8.

---

## 1. What it is

On the admin website, any uploaded recording of a live group (draft, playing
or replaced) has a **Captions** page. The owner pastes the words, plays the
recording and taps as each line starts, corrects any time, chooses how the
words look, and watches a phone-sized preview of the live page that plays the
recording with the captions exactly as the app will. **Done** publishes:
every phone receives two files, the recording and its caption file, and shows
the line being said over the live page.

The sound is still a file on the phone played at the shared clock (LS6, LA5),
so **the words are in step on every phone to the same moment**. There is no
live stream and so no delay to allow for.

## 2. Rules

### The words

- **LC1. Gurbani rule** (CLAUDE.md rule 3, amended for this feature by the
  owner on 2026-12-08). The caption words are typed or pasted by the owner on
  the admin website, so they are a second way Gurbani reaches the app. To keep
  them honest, every Gurmukhi line is **checked against the app's own bani
  text** (`content/source/`): the editor marks each line ✓ (found in a bani,
  letter for letter, spaces and punctuation aside), ✗ (Gurmukhi not found) or
  — (not Gurmukhi: English, a transliteration, an empty pause). A ✗ does not
  stop a publish, because a kirtan may sing words a bani does not have, but it
  is shown in red beside the line and counted beside Done. Nothing is
  generated, translated or corrected by Hazri.
- **LC2. A caption is a line with a start time**, in seconds from the
  recording's 0:00 (the converted loop's, which is what the phone plays and
  what the admin's player plays). A line shows from its start until the next
  line's start; the last line shows to the end of the loop. An **empty line**
  is a pause: nothing is shown from its start.
- **LC3. Limits.** At most 500 lines, each at most 200 characters, times from
  0 to the loop's length, every time later than the one before (two lines at
  the same time are refused with the line numbers named). Lines are trimmed;
  a line break inside one is a space.
- **LC4. Lyrics in.** The editor takes the words pasted one line per caption,
  or a `.txt` or `.lrc` file. An LRC's `[mm:ss.xx]` times are kept (and its
  tags such as `[ar:]` ignored); plain text arrives untimed.

### Timing them

- **LC5. Tap to time.** Tap starts the recording from 0:00 and makes the first
  line current; each press of **Tap** (or the space bar) gives the current line
  the player's time and moves to the next. Untimed lines are marked and stop a
  save.
- **LC6. Corrections.** Every line's time can be typed (`m:ss.s`), nudged by
  ±0.1 s, set to the player's time now, or played from a second before it.
  A whole run of lines can be shifted together (Shift all after this line).

### How they look

- **LC7. The style** is chosen per recording from a fixed set, so every
  choice fits the live page (owner, 2026-12-08, widened the same day):
  **size** small, medium (default), large or extra large (20, 24, 30, 36 sp);
  **colour** white (default), cream (`#FFF3D6`), saffron (`#F2A24E`), gold
  (`#F2C27A`) or sky blue (`#BFE0FF`); **font** the app's Gurmukhi serif
  (Noto Serif Gurmukhi, default) or rounded (Baloo Paaji 2), both already in
  the app; **weight** regular (default) or bold; **how a new line arrives**:
  fades in (default, 250 ms), rises in (350 ms), a light sweeps along it as it
  is said (the part already said in full colour, the rest at 60 %, the light
  at the point the line has reached by time), or at once; **behind the
  words** nothing (default), a dark band or a light band; **place** top
  (under the group's name), middle (default) or bottom (above the buttons);
  **next line** shown faded under the current one, on (default) or off; and a
  **glow** of the words' own colour round the letters, on or off (default).
  Four ready **looks** set every field at once and can be changed after:
  Classic, Kirtan (gold, large, bold, sweep, glow), Gentle (cream, rounded,
  rises in, dark band, bottom) and Big and clear (extra large, rounded, bold,
  dark band, top).
- **LC8. The preview** on the Captions page is the live page at the phone's
  size (390 x 844, scaled): **the group's own scene, moving** (the globe
  turning under ਵਾਹਿਗੁਰੂ, ੴ among the stars, the jot in the shield, drawn by
  the same `tools/design/live_scenes.js` the designs use, placed as the app's
  live page places them), the veil, LIVE, the group's name, and the captions
  in the chosen style and font, driven by the admin's player. Scrubbing the
  player moves the captions, so any line can be checked without waiting for
  it.

### Saving and Done

- **LC9. Save** keeps the captions and style on the version (a draft of the
  captions) without sending anything to phones. Leaving the page with unsaved
  changes asks first.
- **LC10. Done.** On a **draft** recording it saves and publishes the
  recording with its captions (LA14's Publish). On the recording **playing on
  phones** it saves and publishes the captions alone. On a replaced one it
  saves only. Done names how many lines are ✗ before it goes.
- **LC11. Two files.** Publishing writes the captions to Firebase Storage as
  `live/{g}/{n}.captions.{rev}.json` (`rev` counts each publish of that
  version's captions, so a file is never overwritten and a phone never gets a
  half-new one), and `GET /live`'s `audio` gains `captions: {rev, url, size,
  sha256}`, or `null` when the recording has none.
- **LC12. Removing captions.** Saving no lines and pressing Done publishes the
  recording with `captions: null`; phones delete their caption file.

### On the phone

- **LC13. Fetched with the recording.** At the same checks as LA6, with the
  same care as LA9 (a `.part`, the size and SHA-256 compared, then renamed): a
  new recording's captions are fetched right after it; new captions for the
  recording already kept are fetched alone. A caption file that fails is
  fetched again at the next check, and the recording plays without words
  meanwhile; a recording never waits for its captions.
- **LC14. Shown only over their own recording.** The words show when the
  recording sounding (or, with the sound off, the one the page would play) is
  the version the captions belong to. The bundled recording has no captions.
  While a new version waits for its turn at 0:00 (LA5), the old one's words go
  on.
- **LC15. In step.** With the sound on, the line is the one at the player's
  position; with the sound off, at the shared clock's (LS6), so the page shows
  what the sangat hears now. Checked ten times a second; a new line fades in
  over 250 ms.
- **LC16. Hidden while sitting** (LS10): the sitting has its own countdown in
  the middle of the page.
- **LC17. Anything wrong is silent** (CLAUDE.md rule 8): a caption file that
  will not parse is deleted and the page shows no words; `debugPrint` says
  why.
- **LC18. Old phones.** An app from before this feature ignores `captions`
  and plays the recording as before.

### Privacy

- **LC19.** The caption file comes from the same Firebase Storage as the
  recording, with nothing about the person (PRD §8's live recording line, the
  privacy screen and the website's `/privacy` now say "recording and its
  captions"). With a profile, the download report stays the recording's
  (LA11); captions are not counted.

## 3. Scenarios

- **Publish with captions.** Given version 4 of Mool Mantar is a draft with
  twelve timed lines, when the owner presses Done, then version 4 is
  published, `GET /live` names it with `captions.rev` 1, and a phone that
  checks downloads both files and shows the line at the player's position.
- **Correct a time.** Given version 4 is playing with captions rev 1, when the
  owner moves line 3 from 0:12.4 to 0:12.9 and presses Done, then rev 2 is
  written to a new path, phones fetch rev 2 alone (the recording is not
  downloaded again), and line 3 changes 0.5 s later on every phone.
- **A typo.** Given a pasted line "ਸਤਿ ਨਾਮ ਕਰਤਾ ਪੁਰਖੁ" (ਨਾਮੁ without its
  aunkar), then the editor marks it ✗ and Done says "1 line is not found in
  the app's bani text".
- **Untimed.** Given three lines have no time, then Save is refused with
  "Lines 10, 11 and 12 have no time yet".
- **Out of order.** Given line 6 at 0:31.0 and line 7 at 0:30.5, then Save is
  refused with "Line 7 starts before line 6".
- **Caption file fails.** Given the caption download is cut off, then the
  recording plays without words and the file is fetched at the next check.
- **Bad caption file.** Given a kept caption file that is not valid JSON, then
  it is deleted, the page shows no words, and nothing is said to the reader.
- **Remove captions.** Given version 4 plays with captions, when the owner
  clears every line and presses Done, then `captions` is null and phones
  delete their caption file.
- **Sound off.** Given the live page is open with the sound off, then the
  words follow the shared clock.
- **Sitting.** Given a sitting starts, then the captions hide, and come back
  when it ends.

## 4. How it is built, and what to deploy

- `functions/src/live/captions.ts` (validation, the Gurbani check, the file),
  `functions/src/live/gurbani-text.json` (made by
  `tools/live/build_caption_check.py` from `content/source/`, so the check
  never holds typed Gurbani), the routes in `functions/src/routes/live-audio.ts`;
  the admin's Captions page in `admin/src/captions.ts`;
  `lib/features/live/domain/live_captions.dart`, the download in
  `live_audio.dart`, and `LiveCaptionsView` on the live page.
- Tests: `functions/test/unit/live-captions.test.ts`,
  `functions/test/emulator/live-audio.test.ts` (save, Done, rev, null),
  `test/features/live/live_captions_test.dart`.
- **Deploy by hand**: `firebase deploy --only functions`, then
  `npm --prefix admin run build && firebase deploy --only hosting:admin`, then
  `firebase deploy --only hosting:public` for `/privacy`. Then a new APK:
  phones without it play the recording without words.

## 5. Open questions (defaults the build follows)

- **LC-1.** A switch for the reader to turn captions off. Not built: the owner
  chooses per recording whether there are any.
- **LC-2.** A second line under each caption (a meaning or a transliteration).
  Not built; the file format leaves room for it (`sub` per line).
- **LC-3.** Captions for the three bundled recordings. Not built: the words
  arrive only with an upload. Chaupai Sahib's could come from its locked
  timings if the owner wants them.
