# Hazri on the iPhone: building and releasing from Windows

Since 2026-12-12 Hazri is one Flutter code base for Android and iPhone
(PRD §2.4a, ARCHITECTURE §1.4). Nothing in this file needs a Mac: Codemagic
builds and signs the iPhone app on its own Macs, and everything else is done
in a browser.

## What is different on an iPhone, and where

| | Android | iPhone |
|---|---|---|
| Recordings | Opus in Ogg | AAC in `.m4a`, the same name (`playablePath`); bundled copies in `ios/audio/`, Sukhmani Sahib's at `public/audio/sukhmani-sahib.m4a`, a replaced live recording's made by `liveAudioConvert` (21-live-audio LA17) |
| Reminders | `Reminders.kt`, 30 days ahead, the next armed as each fires | The plugin (Apple's notification centre), the nearest 60, moved on at every write and app start |
| Weekly backup | WorkManager at Sunday 00:00 | The catch-up when the app opens (10-backup BK2) |
| Links | App Links, `assetlinks.json` | Universal Links, `apple-app-site-association`; `/verify`'s Open in Hazri names the other host |
| Play's updates, rating card, install referrer | Yes | No (the App Store updates apps itself; an invite opens by its link or code) |
| Keep reminders coming, battery settings | Yes | Hidden: iOS has no such settings |
| Delete my profile | In the app (01-accounts §13.11) | The same |

## One-time setup (Puneet, in a browser)

1. **Apple Developer Program**: enrol at developer.apple.com/programs as an
   individual ($99 a year). Note the **Team ID** (Membership details, ten
   letters and digits).
2. **Identifiers** (developer.apple.com -> Certificates, Identifiers &
   Profiles -> Identifiers -> +): App ID, bundle ID **`app.hazri`**
   (explicit), with **Push Notifications** and **Associated Domains** ticked.
3. **Keys** -> + -> **Apple Push Notifications service (APNs)**. Download the
   `.p8` (only once) and note its Key ID.
4. **Firebase console** -> Project settings -> Your apps -> Add app -> iOS,
   bundle ID `app.hazri`, nickname Hazri iOS. Download
   **GoogleService-Info.plist** and send it to Claude to commit (it is no more
   secret than `android/app/google-services.json`, already in git). Then
   Project settings -> Cloud Messaging -> Apple app configuration -> upload the
   `.p8` with its Key ID and the Team ID.
5. **App Store Connect** (appstoreconnect.apple.com) -> Apps -> + -> New App:
   iOS, name Hazri, primary language English (U.K.) or English (U.S.), bundle
   ID `app.hazri`, SKU `hazri`. Note the app's **Apple ID** (App Information,
   a number).
6. **App Store Connect API key**: Users and Access -> Integrations -> App
   Store Connect API -> Team Keys -> +, name Codemagic, access **App
   Manager**. Download the `.p8` (only once); note the Issuer ID and Key ID.
7. **Codemagic** (codemagic.io, sign in with GitHub, personal account): add
   the repository `puneetsinghnanda/Hazri`; Team/User settings ->
   Integrations -> Developer Portal -> **Connect**, name it exactly
   **Hazri App Store Connect**, with the Issuer ID, Key ID and `.p8` from
   step 6. In the app's Environment variables, group **hazri_ios**:
   `APP_STORE_APPLE_ID` = the number from step 5.
8. **Tell Claude the Team ID** so `public/.well-known/apple-app-site-association`
   names it, then `firebase deploy --only hosting:public` (it also publishes
   Sukhmani Sahib's iPhone recording).
9. **Functions**: `firebase deploy --only functions` (in-app deletion,
   `DELETE /api/v1/profile`, and the iPhone copy of a replaced live recording).

## Each TestFlight build

1. Codemagic -> Hazri -> Start new build -> branch, workflow
   **iOS to TestFlight**. About 20-25 minutes; the free plan has 500 macOS
   minutes a month.
2. It signs with a certificate and profile Codemagic makes through the API
   key, uploads to App Store Connect, and the build appears in TestFlight
   after Apple's processing (10-30 minutes).
3. App Store Connect -> TestFlight -> Internal Testing -> +, a group, add
   testers. An internal tester must be a user of the team: Users and Access
   -> + with their Apple Account email, role **Customer Support** or
   **Marketing** is enough. They install the **TestFlight** app on the iPhone
   and accept the invitation.

## Releasing to the App Store

App Store Connect -> the app -> the iOS version: screenshots (one 6.9" or
6.5" set; iPhone only), description, keywords and promotional text in en,
pa and hi (reuse `store/listing/`), support URL `https://hazri.me`, privacy
policy `https://hazri.me/privacy`, age rating, **App Privacy** (the same
answers as Play's Data safety form: name, email, city, user ID, crash data,
feedback; none used for tracking), then pick the TestFlight build and Submit
for Review. No demo account is needed: there is no sign-in.

## When something changes

- A recording in `assets/audio/`, `assets/live/` or `public/audio/`:
  `python3 tools/ios/build_apple_audio.py`, then
  `/usr/bin/python3 tools/content_pipeline/build_content_db.py`.
  `test/ios/apple_audio_test.dart` fails until both are done.
- The launcher mark: `python3 tools/ios/make_ios_icons.py`.
- A new Android-only feature: put it behind an interface (CLAUDE.md rule 6)
  and decide what the iPhone does; `HostPlatform` (lib/core/platform/host_platform.dart)
  is how the app tells them apart, and a test can set either.

## Not done yet

- **Crashlytics dSYMs** are kept as Codemagic artifacts but not uploaded,
  so an iPhone crash in native code shows addresses rather than names. Dart
  errors are readable as they are.
- **Rate the app on iPhone**: Play's rating card and the menu's Rate row are
  Android's; Apple's own prompt can follow once the App Store listing exists.
- **The photo permission sentence** (`NSPhotoLibraryAddUsageDescription`) is
  English only; `InfoPlist.strings` for pa and hi would translate it.
