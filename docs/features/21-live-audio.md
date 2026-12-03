# 21 · Live audio uploads

**Draft for the owner's approval, 2026-12-03. Nothing here is built.**
Decided with the owner on 2026-12-03 over three rounds. It changes the three
live groups of `15-live-sangat.md`: their recording can now be replaced from
the admin website, and the bundled loop becomes the fallback.

---

## 1. What it is

The owner uploads an MP3 or WAV on the admin website for one of the three live
groups (Naam Simran, Mool Mantar, Chaupai Sahib). Every phone downloads the new
recording, keeps it, and plays it in place of the one in the APK. If anything
goes wrong, the phone plays the APK's recording.

It is **not live streaming** (owner, 2026-12-03). The sound is always played
from a file on the phone; only the choice of file comes from the server.
LS1a stands: the sangat is live, the audio is on the phone.

## 2. Rules

### What the phone holds

- **LA1. Two recordings per group at most.** The **bundled** one, in
  `assets/live/`, which never changes, and the **downloaded** one, the newest
  version the phone has fetched and checked. The downloaded one always plays
  when there is one; the bundled one plays otherwise.
- **LA2. A version replaces the one before.** When version N+1 is checked and
  kept, version N's file is deleted. Until then N keeps playing; if N+1 never
  arrives, N plays on.
- **LA3. Anything wrong falls back to the bundled recording**, at once and in
  silence (CLAUDE.md rule 8): the downloaded file missing, empty, failing its
  checksum at start, or refused by the player. The bad file is deleted and the
  version is fetched again at the next check (LA6). Nothing is shown to the
  reader, and the fallback is written to `debugPrint` and the profile trace.
- **LA4. Removed on the server, removed on the phone.** When the owner presses
  **Remove** for a group (LA14), phones that learn of it delete their
  downloaded file and play the bundled one.
- **LA5. The switch waits for the loop to come round.** A recording that
  becomes current while the page is playing takes over at the old loop's next
  repeat, so nobody hears a cut mid-line. A page opened afterwards starts on
  the new one. The position stays LS6's: seconds since 00:00 IST modulo the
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
  `published`, `retired`), and the original file's name. The group's current
  version is `liveAudio/{groupId}.current` (a number, or null for the bundled
  recording). `GET /live` adds, per group, `audio: {version, url, size,
  sha256, length}` or `audio: null`, read from the three group documents it
  already reads (no extra reads per phone).
- **LA11. Downloaded count, profiles only** (owner, 2026-12-03). After LA9
  passes, a phone with a profile sends `POST /live/audio-downloaded` with the
  group and the version, **once per version**, retried at the next start if it
  fails. The server writes `liveAudio/{groupId}/versions/{n}/phones/{uid}`
  (idempotent: a second report changes nothing) and adds one to the version's
  `downloaded` and to that IST day's figure. Without a profile nothing is sent.
- **LA12. Storage.** The converted file is kept in the project's Firebase
  Storage bucket at `live/{groupId}/{n}.ogg`, readable by anybody (the files
  are the same recitations every phone plays) and written only by the
  Function. Versions are never overwritten: a new upload is a new path.

### The admin website

- **LA13. The Live audio page** (`11-admin.md`), one card per group. **Upload**
  takes an MP3 or WAV of **10 MB at most** and **20 seconds to 15 minutes**
  long. The server converts it as `tools/live/build_loops.py` does the bundled
  ones: mono Opus 48 kbps in Ogg, at −16 LUFS, the last **3 seconds
  crossfaded equal-power into the first** so it repeats with no gap. The
  result is a **draft**, with a player to hear the converted file on repeat
  before anybody else does.
- **LA14. Publish, Remove, and the list.** **Publish** makes a draft current;
  the version it replaces becomes `retired` and its file is kept for 30 days,
  then deleted. **Remove** sets the group back to its bundled recording. Each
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

## 4. Building it (when approved)

- Functions: upload route (admin only), conversion with a bundled `ffmpeg`,
  Storage write, publish / remove / list, `audio` on `GET /live`,
  `POST /live/audio-downloaded`; `storage.rules`.
- App: `LiveAudioStore` (download, check, keep, delete, fall back) behind an
  interface, the switch at the repeat in the live player, the start-up check,
  the report.
- Admin: the Live audio page.
- Docs: PRD §8, the privacy screen (pa, hi, en), `/privacy`, `15-live-sangat.md`
  LS1/LS1a/LS6, `11-admin.md`, `ARCHITECTURE.md`.
- Deploy by hand: Storage enabled in the console, then
  `firebase deploy --only functions,storage,hosting:admin`, then a new APK.

## 5. Open questions (defaults the build follows)

- **LA-1.** Crossfade length: 3 s for every upload (the bundled ones use 2.5-4
  s). The admin could choose it per upload if 3 s ever sounds wrong.
- **LA-2.** A retired version's file is kept 30 days so a phone still on it is
  never left with nothing to fetch.
