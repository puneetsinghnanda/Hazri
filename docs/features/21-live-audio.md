# 21 · Live audio uploads

Decided with the owner on 2026-12-03 over three rounds, approved and **built
the same day**: `functions/src/live/audio.ts` (the conversion),
`functions/src/routes/live-audio.ts`, the `liveAudioConvert` Function,
`storage.rules`, `lib/features/live/data/live_audio.dart`, and the admin's
Live audio page (`11-admin.md` 4.7). It changes the three live groups of
`15-live-sangat.md`: their recording can now be replaced from the admin
website, and the bundled loop becomes the fallback. Schema and API:
`ARCHITECTURE.md` §5.14a and §6.8.

---

## 1. What it is

The owner uploads an MP3 or WAV on the admin website for one of the three live
groups (Naam Simran, Mool Mantar, Chaupai Sahib). Every phone downloads the new
recording, keeps it, and plays it in place of the one in the APK. If anything
goes wrong, the phone plays the APK's recording.

It is **not live streaming** (owner, 2026-12-03). The sound is always played
from a file on the phone; only the choice of file comes from the server.
LS1a stands: the sangat is live, the audio is on the phone.

Since 2026-12-08 an uploaded recording can carry captions: `23-live-captions.md`.

## 2. Rules

### What the phone holds

- **LA1. Two recordings per group at most.** The **bundled** one, in
  `assets/live/`, which never changes, and the **downloaded** one, the newest
  version the phone has fetched and checked. The downloaded one always plays
  when there is one; the bundled one plays otherwise.
- **LA2. A version replaces the one before.** When version N+1 is checked and
  kept, it is the one that plays, and version N's file is deleted at the
  first check after it stops sounding (a looping player may open its file
  again at each repeat, so a file playing is never deleted). Until N+1 is
  kept, N plays on.
- **LA3. Anything wrong falls back to the bundled recording**, at once and in
  silence (CLAUDE.md rule 8): the downloaded file missing, empty, failing its
  checksum at start, or refused by the player. The bad file is deleted and the
  version is fetched again at the next check (LA6); refused a second time,
  not again in that session. Nothing is shown to the reader, and the fallback
  is written to `debugPrint`.
- **LA4. Removed on the server, removed on the phone.** When the owner presses
  **Remove** for a group (LA14), phones that learn of it play the bundled one
  and delete their downloaded file. An answer from a server older than this
  feature, with no `audio` at all, changes nothing on the phone.
- **LA5. The new recording starts from its beginning.** A recording that
  becomes current while the page is playing (noticed within 15 seconds) takes
  over at the moment every phone's copy of it comes round to 0:00 (seconds
  since 00:00 IST modulo its length), so it is heard from its first word; the
  old one fades out over the second and a half before. A page opened
  afterwards starts on the new one. The position stays LS6's, with the
  **playing** recording's length, so every phone on the same version is at the
  same second.

### When the phone learns of a new version

- **LA6. Twice.** (a) **At app start**, once a session, in the background:
  `GET /live` (which every phone already calls, with or without a profile)
  now carries each group's current version, and a new one is downloaded at
  once, so it is on the phone before the reader opens a live group. (b) **While
  a live page is open**, through LS7's check every two minutes, so an upload
  made during a listen is heard from the next repeat (LA5).
- **LA7. On any connection**, Wi-Fi or mobile data: a converted recording is
  about 1-2 MB. One download at a time; a download that fails is retried at the
  next check, never in a loop.
- **LA8. Every phone downloads, with or without a profile** (owner,
  2026-12-03), so everybody in a group hears the same recording. Only a phone
  with a profile is counted (LA11).
- **LA9. Checked before it is kept.** The file is written to a temporary path,
  its size and SHA-256 compared with what `GET /live` named, and only then
  moved into place (as `recitation_downloads.dart` does for Sukhmani Sahib).
  A mismatch deletes it.

### What the server holds

- **LA10. A version** per upload, in `liveAudio/{groupId}/versions/{n}`:
  the number (1, 2, ...), the file's path in Storage, its size, SHA-256 and
  length in seconds, who uploaded it and when, its state (`draft`,
  `published`, `retired`, or `converting` and `failed` before it is a draft),
  and the original file's name. The group's current version is
  `liveAudio/{groupId}.current` (a number, or null for the bundled
  recording). `GET /live` adds, per group, `audio: {version, url, size,
  sha256, seconds}` or `audio: null`, carried in the snapshot it already
  reads (no extra reads per phone); publish and remove rebuild it at once.
- **LA11. Downloaded count, profiles only** (owner, 2026-12-03). After LA9
  passes, a phone with a profile sends `POST /live/audio-downloaded` with the
  group and the version, **once per version**, retried at the next start if it
  fails. The server writes `liveAudio/{groupId}/versions/{n}/phones/{profileId}`
  with the IST day (idempotent: a second report changes nothing), and the
  admin's figures are `count()`s over those, so phones reporting at once never
  queue on one document. Without a profile nothing is sent. Deleting a
  profile on the admin website deletes its rows (`11-admin.md` 4.4).
- **LA12. Storage.** The converted file is kept in the project's Firebase
  Storage bucket at `live/{groupId}/{n}.ogg`, readable by anybody (the files
  are the same recitations every phone plays) and written only by the
  Function. Versions are never overwritten: a new upload is a new path.

### The admin website

- **LA13. The Live audio page** (`11-admin.md`), one card per group. **Upload**
  takes an MP3 or WAV of **10 MB at most** and **20 seconds to 15 minutes**
  long. The `liveAudioConvert` Function converts it as
  `tools/live/build_loops.py` does the bundled ones: mono Opus 48 kbps in Ogg,
  one gain bringing it to −16 LUFS without lifting a peak above −1 dBFS (no
  compression, no limiter), the last **3 seconds crossfaded equal-power into
  the first** so it repeats with no gap. The result is a **draft**, with a
  player to hear the converted file on repeat before anybody else does; a file
  it cannot read, or one too short or too long, is marked failed with why.
- **LA14. Publish, Remove, and the list.** **Publish** makes a draft current;
  the version it replaces becomes `retired` and its file is kept for 30 days
  (and can be published again meanwhile), then deleted at the next publish or
  remove. **Remove** sets the group back to its bundled recording. Each
  version is listed with when it was published, its length and size, and
  **Downloaded: N** with the figure by day. A draft that is never published can
  be deleted.
- **LA15. Gurbani rule** (CLAUDE.md rule 3). Beside Upload: "Upload only a
  recording you have the right to share. Nothing is generated or changed but
  its loudness and the fade at the repeat." The conversion changes nothing
  else.

### Privacy

- **LA16. Two new lines on PRD §8's closed list**, in the same change as the
  privacy screen and the website's `/privacy`: **every phone** downloads a live
  group's new recording from the project's Firebase Storage
  (`firebasestorage.googleapis.com`), sending nothing but the request; and
  **with a profile**, which recording it downloaded (the group and the version).

- **LA17. An AAC copy for iPhones** (2026-12-12). iOS cannot play Ogg, so
  `liveAudioConvert` also writes `live/<group>/<version>.m4a` (AAC 64k, mono,
  48 kHz, the same length as the loop) and the DTO carries `apple: {url,
  size, sha256}`. An iPhone downloads only that copy, checked the same way;
  with none it plays its bundled `.m4a` loop. A failed AAC encode only logs;
  the Ogg version still publishes. Old versions' copies go with them.

## 3. Scenarios

- **New upload reaches a phone.** Given version 2 of Mool Mantar is published,
  when a phone playing the bundled one starts the app, then it downloads
  version 2, checks it, keeps it, and opens Mool Mantar on version 2.
- **Mid-listen.** Given a phone is playing Mool Mantar version 2, when version
  3 is published, then within two minutes it is downloaded and plays from the
  next repeat; version 2's file is deleted.
- **Failed download.** Given a phone holds version 2, when version 3's download
  is cut off, then version 2 plays on, nothing is shown, and version 3 is
  fetched at the next check.
- **Wrong checksum.** Given the file downloaded for version 3 does not match its
  SHA-256, then it is deleted and never played.
- **Damaged file.** Given the kept file for version 3 is refused by the player,
  then the bundled recording plays at once, nothing is shown, and version 3 is
  downloaded again at the next check.
- **Offline.** Given no connection, then the downloaded recording, or else the
  bundled one, plays as today.
- **Remove.** Given a phone holds version 3, when the owner presses Remove,
  then at its next check the phone deletes the file and plays the bundled
  recording.
- **Counted once.** Given a phone with a profile has reported version 3, when
  it reports it again, then Downloaded stays the same.
- **No profile.** Given a phone without a profile, then it downloads and plays
  version 3 and sends nothing else.
- **Too big.** Given a 12 MB WAV, then Upload refuses it with "The file must be
  10 MB or less."

## 4. How it is built, and what to deploy

- Tests: `functions/test/unit/live-audio.test.ts` (the conversion with the
  real ffmpeg: the seam is no bigger a step than any inside the loop, watched
  failing with the crossfade taken out), `functions/test/emulator/live-audio.test.ts`
  (upload to count), `test/features/live/live_audio_test.dart` (the phone:
  checksum and inUse guards watched failing).
- **Deploy by hand, in this order**: Storage turned on in the Firebase
  console (Build -> Storage, the default bucket
  `hazri-dfcc1.firebasestorage.app`); `firebase deploy --only
  functions,storage` (the Functions install `ffmpeg-static`, which fetches its
  binary during the build); `npm --prefix admin run build && firebase deploy
  --only hosting:admin`; `firebase deploy --only hosting:public` for
  `/privacy`. Then a new APK: phones without it keep playing the bundled
  recordings and never see an upload.
- The upload reaches the Function through Hosting's `/api/**` rewrite, whose
  request limit (32 MB) is well over the 10 MB allowed.

## 5. Open questions (defaults the build follows)

- **LA-1.** Crossfade length: 3 s for every upload (the bundled ones use 2.5-4
  s). The admin could choose it per upload if 3 s ever sounds wrong.
- **LA-3.** A version replaced while somebody listens is heard to its fade
  rather than to its own end: the new one starts on the shared clock, so one
  of the two must give way.
- **LA-2.** A retired version's file is kept 30 days so a phone still on it is
  never left with nothing to fetch.
