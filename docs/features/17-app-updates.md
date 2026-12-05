# 17 · In-app updates

**Decided and built 2026-11-29** (1.0.0). Asked for by the owner the same day
("the app checks if a new version is available and updates in the
background"). Three ways to tell somebody an update is ready were drawn in
`design/review/app-update-options.png` (A, B, C, by
`tools/design/review_app_update.py`); **the owner chose B**: Google Play's
own sheet, then a quiet bar above the tabs. The screens are designs 144-146.
It is not one of PRD §2.3's seven Phase 3 items; PRD §2.3 and §8 were
amended for it.

Why this exists: Hazri went live on 2026-11-27 and early releases carry fixes
people need (the profile fixes of 2026-11-21, for one). Play updates most
phones by itself, but not all: auto-update off, update over Wi-Fi only on a
phone that is rarely on Wi-Fi, or Play waiting days to update an app in use.
This brings a fix to them within a day of their opening the app.

---

## 1. What it is, and what it is not

- **Google Play's own In-App Updates**, the *flexible* kind: Play downloads
  the update in the background while Hazri is in use, and installs it when
  Hazri restarts. Google's Play Core `app-update` library is called from
  Hazri's own Android code (`PlayCore.kt`, channel `app.hazri/play`), as the
  install referrer is, rather than through a plugin. Hazri sends nothing; the check is between the
  phone and Google Play, as Play's own update is.
- **Only for an install from Google Play.** A phone that installed the APK
  from GitHub has nothing to check against, and the check says so quietly.
- **Not an immediate (blocking) update.** Play also offers one that takes the
  whole screen until the update is done. Hazri never uses it (AU8): nobody is
  stopped from doing paath to install an update.
- **Not a version check on Hazri's own server.** Play is the only source of
  what version is newest; there is no endpoint and no Firestore read.

## 2. Rules

- **AU1. When it checks.** At app start and when the app comes back to the
  front, at most once a calendar day (`app_update_checked_v1`), and only with
  a connection. A failed check is retried at the next start that day; it
  never shows an error.
- **AU2. What it checks for.** An update Play says is available, and allowed
  as *flexible*. Nothing else (no priority, no staleness) in this version.
- **AU3. How it says so (option B).** **Play's own sheet** at a calm app
  start (AU6): "Update available", **Update** or **No thanks**, drawn by Play
  in the phone's language (design 144). After Update, a dark bar above the
  tabs shows **Downloading the update…** with its progress (145), and then
  **Update downloaded** with **Restart** (146). After No thanks, Play is not
  asked again for 3 days (`app_update_declined_v1`). An update Play has
  already downloaded shows the Restart bar at once, with no sheet.
- **AU4. The download carries on in the background**, while Hazri is in use
  or in the background, and survives the screen going off. It uses whatever
  Play allows (Play itself follows the phone's Wi-Fi-only setting).
- **AU5. Installing.** When the download is done, **Restart** installs it and
  opens Hazri again. If nobody taps Restart, Hazri asks Play to install it the
  next time Hazri goes to the background (Play installs it without showing
  anything, and Hazri opens updated next time). So an update never needs a
  second tap and never interrupts.
- **AU6. Never in the middle of something.** Play's sheet is asked for only
  at a calm moment: Today showing, setup done, nothing playing, no Simran
  sitting, no badge sheet waiting and no sheet or dialog open, two seconds
  after the app comes to the front or Today appears. The bar hides while a
  recitation plays or a sitting runs.
  AU5's install on leaving still happens: leaving is the end of the paath.
- **AU7. In every language and in elder mode**, at elder sizes; the strings
  are in the ARB files. Play's own sheet is in the phone's language, drawn by
  Play.
- **AU8. Never an immediate update**, and never a notification about an
  update: the Play Store already sends its own.

## 3. Strings

| Key | English |
|---|---|
| `updateDownloading` | Downloading the update… |
| `updateDownloaded` | Update downloaded |
| `updateRestart` | Restart |
| `privacyPhonePlay` | Updates and the rating card: they go through Google Play on this phone, and Hazri never sees your rating |

The sheet's own words are Play's.

## 4. Storage

`app_update_checked_v1` (the local date of the last check) and
`app_update_declined_v1` (the date No thanks was tapped). Kept on the phone;
ARCHITECTURE §3.9.4.

## 5. Scenarios

| # | Given | When | Then |
|---|---|---|---|
| AU-1 | Installed from Play, 1.0.1 on Play, phone on 1.0.0 | App opens with a connection | Play's sheet shows once that day |
| AU-2 | AU-1, Update tapped and confirmed | Download finishes | Restart shows; tapping it installs and reopens Hazri on 1.0.1 |
| AU-3 | AU-2, Restart never tapped | Hazri goes to the background | Play installs it; Hazri opens on 1.0.1 next time |
| AU-4 | A recitation is playing | The check finds an update | Nothing shows until the recitation stops and Today shows |
| AU-5 | Installed from GitHub's APK | App opens | Nothing shows, nothing is reported |
| AU-6 | No connection | App opens | No check; checked at the next start with a connection |
| AU-7 | Checked earlier today | App comes back to the front | No second check |
| AU-8 | No thanks tapped | App opens the next two days | Play is not asked; on the third day it is |

## 6. Testing

Play's in-app updates cannot be exercised by a unit test or on a phone
installed from the APK. The rules sit behind the `PlayStore` interface
(`lib/features/play/data/play_store.dart`, CLAUDE.md rule 6) with a fake in
`test/features/play_test.dart` (AU1, AU3, AU4, AU5, AU6 and the bar); the
real flow is checked once by hand with Play's **internal app sharing** (two
builds with different version codes).

## 7. Decided

| # | Question | Answer |
|---|---|---|
| AU-a | A, B or C | **B** (owner, 2026-11-29) |
| AU-b | "What's new" in the card | No card in B; Play's sheet shows what Play shows |
