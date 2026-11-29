# 17 · In-app updates

**Proposed 2026-11-29, for the owner's review. Not built.** Asked for by the
owner the same day ("the app checks if a new version is available and updates
in the background"). Three ways to tell somebody an update is ready are drawn
in `design/review/app-update-options.png` (A, B, C), drawn by
`tools/design/review_app_update.py`; the owner picks one and the rules below
take its name. It is not one of PRD §2.3's seven Phase 3 items, so PRD §2.3
and §8 are amended when it is approved.

Why this exists: Hazri went live on 2026-11-27 and early releases carry fixes
people need (the profile fixes of 2026-11-21, for one). Play updates most
phones by itself, but not all: auto-update off, update over Wi-Fi only on a
phone that is rarely on Wi-Fi, or Play waiting days to update an app in use.
This brings a fix to them within a day of their opening the app.

---

## 1. What it is, and what it is not

- **Google Play's own In-App Updates**, the *flexible* kind: Play downloads
  the update in the background while Hazri is in use, and installs it when
  Hazri restarts. Through the `in_app_update` plugin, which wraps Google's
  Play Core app-update library. Hazri sends nothing; the check is between the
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
- **AU3. How it says so.** *Option A, B or C, the owner's choice:*
  - **A. A card on Today**, at the top: "A new Hazri is ready", the version
    and what is new in a line, and **Update**. Update opens Play's short
    confirm; the card then shows the download, and at the end **Restart**.
    *Not now* (swipe away) hides it until the next day's check.
  - **B. Play's own sheet at app start**: "Update available", **Update** or
    **No thanks**. After Update, a dark bar above the tabs shows the download
    and then **Restart**. After No thanks, Play is not asked again for
    3 days.
  - **C. A red dot on the menu button** and **Update Hazri** at the top of
    the menu; the same bar as B once it has downloaded.
- **AU4. The download carries on in the background**, while Hazri is in use
  or in the background, and survives the screen going off. It uses whatever
  Play allows (Play itself follows the phone's Wi-Fi-only setting).
- **AU5. Installing.** When the download is done, **Restart** installs it and
  opens Hazri again. If nobody taps Restart, Hazri asks Play to install it the
  next time Hazri goes to the background (Play installs it without showing
  anything, and Hazri opens updated next time). So an update never needs a
  second tap and never interrupts.
- **AU6. Never in the middle of something.** Nothing of AU3 shows, and no
  install starts, while a recitation is playing, a Simran or live sitting is
  running, or a quiz is open. It waits for the next time Today is showing.
  AU5's install on leaving still happens: leaving is the end of the paath.
- **AU7. In every language and in elder mode**, at elder sizes; the strings
  are in the ARB files. Play's own sheet is in the phone's language, drawn by
  Play.
- **AU8. Never an immediate update**, and never a notification about an
  update: the Play Store already sends its own.

## 3. Strings (option A; B and C use the subset they show)

| Key | English |
|---|---|
| `updateReadyTitle` | A new Hazri is ready |
| `updateReadyBody` | Version {version} |
| `updateAction` | Update |
| `updateDownloading` | Downloading the update |
| `updateDownloadingBody` | You can keep using Hazri |
| `updateDoneTitle` | Update ready |
| `updateDoneBody` | Restart now, or it installs by itself when you leave Hazri |
| `updateRestart` | Restart |

## 4. Storage

`app_update_checked_v1` (the local date of the last check) and, for B,
`app_update_declined_v1` (the date No thanks was tapped). Kept on the phone;
in ARCHITECTURE's preferences table when built.

## 5. Scenarios

| # | Given | When | Then |
|---|---|---|---|
| AU-1 | Installed from Play, 1.0.1 on Play, phone on 1.0.0 | App opens with a connection | Option A/B/C shows once that day |
| AU-2 | AU-1, Update tapped and confirmed | Download finishes | Restart shows; tapping it installs and reopens Hazri on 1.0.1 |
| AU-3 | AU-2, Restart never tapped | Hazri goes to the background | Play installs it; Hazri opens on 1.0.1 next time |
| AU-4 | A recitation is playing | The check finds an update | Nothing shows until the recitation stops and Today shows |
| AU-5 | Installed from GitHub's APK | App opens | Nothing shows, nothing is reported |
| AU-6 | No connection | App opens | No check; checked at the next start with a connection |
| AU-7 | Checked earlier today | App comes back to the front | No second check |
| AU-8 | Option B, No thanks tapped | App opens the next two days | Play is not asked; on the third day it is |

## 6. Testing

Play's in-app updates cannot be exercised by a unit test or on a phone
installed from the APK. The rules sit behind an `AppUpdates` interface
(CLAUDE.md rule 6) with a fake for widget tests of AU1-AU7; the real flow is
checked once by hand with Play's **internal app sharing** (two builds with
different version codes) before release.

## 7. Open

| # | Question | Default |
|---|---|---|
| AU-a | A, B or C | **Owner to choose** |
| AU-b | Show "what's new" in the card (A)? It would come from a line we write per release | Version number only |
