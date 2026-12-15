# 22 · Noor, the guide

**Decided 2026-12-03 and 2026-12-04, built 2026-12-04.** The owner made seven
short videos of a guide, **Noor**, who explains the Sangat tab in Punjabi,
and chose how Noor appears from six bubble styles: **B6** (design 149), a
round face at the foot of the screen with an orange ring that fills over the
whole tour, the name tag "Noor · N of 7", and Pause, Skip and ×.

Noor explains **the app only**. Nothing Noor says or shows is Gurbani, and no
Guru is shown (CLAUDE.md rule 3). Noor is a guide, never a notification.

---

## 1. The tour

| Part | Clip | What is on screen | Lit up as Noor speaks |
|---|---|---|---|
| 1 | `sangat-s01.mp4` | Discover | the two tabs |
| 2 | `sangat-s02.mp4` | Discover | each live card in turn |
| 3 | `sangat-s03.mp4` | the Naam Simran live page, sound off | the listening count, then the cities and who joined |
| 4 | `sangat-s05.mp4` | Discover, scrolled to the built-in groups | each built-in row, then Join |
| 5 | `sangat-s06.mp4` | My groups | Create group, then your group or the example |
| 6 | `sangat-s07.mp4` | the invite sheet for that group | languages, WhatsApp, the message, Copy code |
| 7 | `sangat-s08.mp4` | that group's page | the ring, the globe, the three figures |

The clips are numbered as the owner made them; S04 and S09 were made and not
wanted. Each is about ten seconds, 540 x 960, H.264 with AAC at -16 LUFS,
**bundled in `assets/noor/`** (about 5.6 MB), so the tour plays offline and
fetches nothing. The times at which each part lights a widget are in
`lib/features/noor/domain/noor_tour.dart` (`noorSangatTour`) and were set by
eye; a cue that is early or late is corrected there.

## 2. Rules

- **NR1. Once, on the first open.** The first time the Sangat tab is shown
  after setup, at a calm moment (NR2), the whole tour plays, from part 1 to
  part 7. `noor_sangat_seen_v1` (shared preferences, on the phone only) is
  set when it starts, so a tour closed with × or cut short by leaving the tab
  is not offered again.
- **NR2. Only at a calm moment.** Nothing playing (a recitation, a live
  group, a saakhi), no sitting, no badge waiting, no sheet or page over the
  tab, the tab in view. If the first open is not calm, Noor waits for the
  next open that is. Never a notification.
- **NR3. The "?" beside the Sangat header** plays the whole tour again, in
  one go, at any time. It is the only way to see it again.
- **NR4. Punjabi voice only**, in every app language. Under the bubble a
  caption names each part in the app's language (§3). When the owner gives
  the words Noor says, the caption becomes those words.
- **NR5. The example group.** For parts 5-7 the tour uses the person's own
  group, the first running group they created or are in that is not a
  built-in one. Without one it shows an **example group**, marked
  **Example**, made on the phone for the tour: it is never sent, never kept,
  and gone when the tour ends.
- **NR6. The live page is silent.** Part 3 shows the live page with the
  sound off. The live group does not play, listening is not counted, and the
  page asks the server for nothing: it shows the counts the phone has.
- **NR7. Look only.** While Noor plays, a tap anywhere on the screen does
  nothing: Join, WhatsApp, Copy code, the tabs, the cards. Only Noor's own
  Pause, Skip and × respond, and the "?" is hidden.
- **NR8. Back where you were.** When the tour ends or × is tapped, the person
  is on the Sangat tab, on the tab (Discover or My groups) they were on, at
  the top, and nothing has changed: no group joined, no invite made.
- **NR9. Offline.** The screens show what the phone has; Noor plays because
  the clips are bundled. A count the phone does not have shows "Waiting for
  the sangat…" as it does without Noor.
- **NR10. The controls.** Pause stops Noor where Noor is and becomes Play.
  Skip goes to the next part; on part 7 it ends the tour. × ends the tour at
  once. The ring is the share of the whole tour heard so far.
- **NR11. Leaving ends it.** Moving to another tab, opening a page over the
  tab, or the app going to the background pauses Noor; another tab ends the
  tour (NR8).
- **NR12. The face.** The bubble shows Noor's face, cropped from the clip,
  the crop widening as the clip's camera moves in, so the face stays the same
  size. A competition clip (§7) moves in its own way, so each names where the
  face is at its start and at 8 s (`faceEnd`).
- **NR13. The gold "?"** (owner, 2026-12-15, from the preview
  `quiz-competition/noor/preview/`). The "?" that plays a tour is a gold
  circle with a maroon mark (`NoorAskButton`), the same on Sangat and on the
  competition page. A soft ring spreads from it every 4.5 s and it gives a
  small wiggle every 9 s, so a person notices it and can come back to it
  later; once that tour has been seen the wiggle stops and the ring comes
  every 8 s. It is hidden while its tour plays.

## 3. Strings

| Key | en |
|---|---|
| `noorName` | Noor |
| `noorPartOf` | Noor · {n} of {total} |
| `noorAsk` | Hear Noor explain Sangat |
| `noorPause` / `noorPlay` | Pause / Play |
| `noorSkip` | Skip |
| `noorClose` | End the tour |
| `noorExample` | Example |
| `noorExampleGroup` | Family Japji Sahib |
| `noorTopic1`-`noorTopic7` | Welcome to Sangat · The three live groups · Listening, and who has joined · The sangat's own groups · A group of your own · Invite your family · The group's globe |
| `noorCompAsk` | Hear Noor explain the quiz |
| `noorCompTopic1`-`noorCompTopic6` | The Sahibzade Shaheedi Quiz · A round each day · Five questions, 30 seconds, one try · Ties, and your Hazri card · Prizes and the certificate · Bring everyone along |

The Punjabi and Hindi are Claude's draft and want a native ear.

## 4. Storage

`noor_sangat_seen_v1` and `noor_comp_seen_v1` (bool, shared preferences,
ARCHITECTURE §9). Nothing else is kept and nothing is sent: PRD §8 does not change.

## 5. Scenarios

- **NR-1.** Given setup is done and the tour has not been seen, when the
  Sangat tab opens with nothing playing, then Noor plays part 1 and the flag
  is set.
- **NR-2.** Given a recitation is playing, when the Sangat tab opens, then
  Noor does not start and the flag stays unset.
- **NR-3.** Given the tour has been seen, when the tab opens, then Noor does
  not start; when "?" is tapped, the tour plays from part 1.
- **NR-4.** Given Noor is on part 2, when Skip is tapped, then part 3 plays
  with the live page silent and no listening started.
- **NR-5.** Given Noor is playing, when Join on a built-in row is tapped, then
  nothing happens.
- **NR-6.** Given someone with no group of their own, when part 5 plays, then
  a group marked Example is on My groups; when the tour ends, it is gone.
- **NR-7.** Given the person was on Discover, when × is tapped on part 6,
  then the invite sheet is gone and Discover is showing.
- **NR-8.** Given Noor is playing, when Pause is tapped, then the clip stops
  and Play shows; Play goes on from there.
- **Failure: NR-9.** Given the clip cannot be opened, then that part is
  skipped quietly (logged with `debugPrint`, CLAUDE.md rule 8), and the tour
  goes on.

## 6. Testing

`test/features/noor/noor_test.dart` drives the tour with `FakeNoorPlayer`
(the `NoorPlayer` interface, CLAUDE.md rule 6) and the real Sangat screen:
NR-1 to NR-8; `test/features/noor/noor_comp_test.dart` the real competition
page, NR-C1 to NR-C4 and NR13's timing. The video_player adapter runs only on
a phone.

## 7. The competition page's tour (owner, 2026-12-15)

The owner made six more clips of Noor, about eight seconds each, explaining
the Sahibzade Shaheedi Quiz on its page (`24-quiz-competition.md` QC14a),
from the script in project files `quiz-competition/noor/`. They are
`assets/noor/comp-s01.mp4` to `comp-s06.mp4` (540 x 960, H.264 with AAC at
-16 LUFS, about 3.7 MB together) and play in the same bubble, B6.

| Part | Clip | Lit up as Noor speaks |
|---|---|---|
| 1 | `comp-s01.mp4` | the title and dates |
| 2 | `comp-s02.mp4` | the rounds, then today's round (or the next to play) |
| 3 | `comp-s03.mp4` | the tiles: five questions, 30 seconds, one try |
| 4 | `comp-s04.mp4` | the tiles: ties, then your Hazri card |
| 5 | `comp-s05.mp4` | the prizes, then the certificate line |
| 6 | `comp-s06.mp4` | Invite family in the top bar, then Invite family to play |

The page scrolls to each lit part. NR1 to NR11 hold as on Sangat, with these
differences: the flag is `noor_comp_seen_v1` (NR1); the page is the only
screen, so NR5, NR6 and the tab of NR8 do not apply, and the end returns the
page to the top; the "?" is in the top bar before Invite family (NR3,
NR13); leaving the page ends the tour (NR11). The cue times are in
`noorCompetitionTour` and were set by eye from the script, not by ear.

- **NR-C1.** Given the page has not shown the tour, when it opens with
  nothing playing, then part 1 plays and `noor_comp_seen_v1` is set.
- **NR-C2.** Given the tour has been seen, when the "?" is tapped, then the
  tour plays from part 1.
- **NR-C3.** Given part 5 is at 6 s, then the certificate line is lit and on
  screen; when the last clip ends, the tour ends and the "?" is back.
- **NR-C4.** Given Noor is playing, when Invite family is tapped, nothing
  happens.
