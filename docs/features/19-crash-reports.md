# 19. Crash reports

Decided by the owner on 2026-12-02, for 1.0.2: Firebase Crashlytics in the
app, **on by default**, with a switch in Settings. It brings forward the
Crashlytics half of Phase 3's item 3.6 (PRD §2.3); usage analytics stay off,
and the Analytics half of 3.6 is unchanged.

## 1. Why

Hazri goes to a group on many makes and models of phone. Before this, an
error on somebody else's phone reached the owner only if that person said
so. Android vitals on Play sees only crashes and freezes, not the errors a
Flutter app survives (a screen that fails to build, a check that fails), and
those are where "works on mine, not on theirs" lives. CLAUDE.md rule 8 says
the reader is never told of the app's shortcomings; this is how the developer
is.

## 2. Rules

- **CR1. Every error nothing else caught is reported, as fatal:** a crash of
  the Dart code or of Hazri's Android code, a widget that fails to build or
  lay out (`FlutterError.onError`), an error in asynchronous code
  (`PlatformDispatcher.onError`), and, on Android 11 and later, a freeze
  ("app not responding"). `installCrashHandlers` in
  `lib/core/backend/crash_reporter.dart`, at start-up before anything else
  opens. A report made offline is kept and sent at the next start.
- **CR2. A problem the app recovered from quietly is reported, as non-fatal**,
  with a fixed name for where (`reportRecovered`): today `user.db` set aside as
  unreadable (PRD 1.9) and a profile check that failed in a way other than the
  network or the server's answer. A new quiet recovery adds a
  `reportRecovered` call; it never adds a message for the reader (rule 8).
- **CR3. What a report holds, and what it never holds.** Where in the code,
  the error's type and, for CR1, its message; Hazri's version and build; the
  phone's make, model and Android version; free memory and storage; the time;
  and Crashlytics' own random installation number. **Never** the reader's
  name, email, city, diary, goals or anything typed, and never the anonymous
  uid (`setUserIdentifier` is not called). A CR2 report carries the error's
  type and the place, never its message, so nothing typed or sent by the
  server travels with it.
- **CR4. On by default; the reader can switch it off.** Settings ->
  **Send crash reports** (`crash_reports_enabled`, ARCHITECTURE §3.8). Off
  stops reports at once (`setCrashlyticsCollectionEnabled(false)`) and from
  every later start, because `main()` reads the key before Crashlytics is
  used. The row replaces the inert "Share anonymous usage & crash reports"
  switch.
- **CR5. The steps before an error go with it.** Each line of the profile
  trace (`01-accounts.md` R14) is also a Crashlytics log line, sent only with
  the next report. The trace holds no name, email or city and the uid's last
  four characters only.
- **CR6. The reader is told, in the privacy page, never in the moment.** No
  prompt, banner or notification when a report is sent (rule 8). The app's
  privacy page has a **Crash reports** section (what it holds, what it never
  holds, the switch), the website's `/privacy` says the same, and Play's Data
  safety form declares crash logs and diagnostics. The three change together
  (PRD §8.3), so **the website's page is deployed when 1.0.2 is released, not
  before**.
- **CR7. Traces are readable.** Dart traces are not obfuscated (no
  `--obfuscate`). Release builds minify the Android code, so
  `android/app/proguard-rules.pro` keeps Hazri's own Android class names and
  every class's source file and line numbers. The Crashlytics Gradle plugin
  (which would upload R8's mapping file) is not used: it cannot be compiled
  from a session's sandbox, where Google Maven is unreachable, and a wrong
  version breaks the release build. Library frames may stay obfuscated.
- **CR8. Only Hazri's own builds report.** Without Firebase (a test, a fork,
  a phone where Firebase failed to start) the reporter is `NoCrashReporter`
  and sends nothing.

## 3. Reading and acting on reports

Firebase Console -> Crashlytics lists each issue by the number of people it
reaches, with the line of code, the phones and Android versions, the app
versions, and the logs of CR5. Email alerts (Project settings -> Alerts) come
for a new fatal issue, a regression (an issue closed and seen again in a
newer version) and a fast-rising one. An issue is fixed by reproducing it in
a test at the seam it lives at, then closing it in the console; if it returns
in a later version Crashlytics reopens it.

## 4. Scenarios

| # | Given | When | Then |
| --- | --- | --- | --- |
| CR-a | Crash reports on | A widget throws while building | One fatal report with the error and its trace (CR1) |
| CR-b | Crash reports on | A restored `user.db` fails its check | It is set aside, the reader sees a clean diary and no message, and one non-fatal report says `user.db unreadable, set aside` (CR2, rule 8) |
| CR-c | A profile check fails with an error whose message holds a name | It is reported | The report holds the error's type and `profile check`, not the name (CR3) |
| CR-d | A fresh install | Settings opens | Send crash reports is on (CR4) |
| CR-e | Crash reports on | The reader switches them off | Crashlytics collection is off at once, and `crash_reports_enabled` is false for the next start (CR4) |
| CR-f | A test or a phone without Firebase | An error happens | Nothing is sent (CR8) |

`test/core/crash_reports_test.dart` holds CR-a, CR-b, CR-c, CR-d and CR-e;
each was watched failing with its guard broken.

## 5. Done by hand

- **Play Console -> App content -> Data safety**: declare *Crash logs* and
  *Diagnostics* under App info and performance, collected, not shared,
  processed for analytics (app functionality and diagnostics), optional
  (the reader can switch it off), encrypted in transit.
- **Firebase Console -> Crashlytics**: open it once so the project is
  enabled, then set the email alerts.
- **`firebase deploy --only hosting:public`** when 1.0.2 is released (CR6).
