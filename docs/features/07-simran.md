# 7. Simran and the globe

Rewritten 2026-10-07 with Puneet Singh Nanda. It replaces the earlier version
of this file entirely, including its "sitting now" heartbeat and "sat today"
counts. Every decision in Section 11 was confirmed by the owner on 2026-10-07.

## 0. Implementation directive (mandatory, read first)

1. **No inference.** Every behaviour, field, endpoint, limit and string comes from this document.
2. **The UI stays as it is** (owner, 2026-10-07): the wordmark, ੴ rule, verse, globe, legend and controls of the current screen. This document changes what the legend says, what the dots mean and where their numbers come from.
3. **Stop on ambiguity.** If anything required is missing or contradictory, stop and ask the developer.
4. **A sitting never needs the network.** Attendance and the globe are extras: when the server cannot be reached the sitting runs, is logged and marks hazri exactly as offline (`04-goals.md` §4.4).
5. **Server access follows the Profile PRD**: every call goes through the `api` Cloud Function under `/api/v1` with the anonymous ID token (`01-accounts.md` §6.0); Firestore rules deny all client access.
6. **No person is identifiable from the globe.** Nothing finer than a city from the app's own list, and no uid, name or count of one that could single somebody out beyond what a city total already shows.
7. **Strings are localised** in `pa`, `hi` and `en`; the implementer writes `pa` and `hi` and the owner verifies them (`01-accounts.md` §13.9).
8. **Done means tested.** Section 10 passes, `flutter analyze` is clean and `flutter test` passes.

## 1. Overview and requirement traceability

The Simran screen runs a sitting of Naam Simran and shows a globe of the sangat. Everybody with a profile is placed on the globe by the city in their profile, which is set when the profile is created. The first time somebody opens the app each day, the app marks their attendance once. The globe shows three kinds of dot: you, the people who opened the app today, and everybody else.

| Req # | Requirement (summary) | Where specified |
| --- | --- | --- |
| M1 | The UI stays as it is | 0.2 |
| M2 | With no simran goal, a sitting is 5 minutes | 4.1 |
| M3 | With Naam Simran in the goal, its minutes are the sitting's length | 4.1 |
| M4 | Three legend entries: You (orange, blinking on your city), Live (green), Here today (blue) | 2, 4.4, 8.1 |
| M5 | Dots grow with the number of users in a city | 4.5 |
| M6 | The first app open of the day marks attendance, once, with a local flag so no second call is made that day | 4.2, 6.1 |
| M7 | Opening Simran fetches the globe, counted by country, state and city, as light as possible | 4.3, 6.2 |
| M8 | The globe refreshes every 2 minutes | 4.3 |
| M9 | Server schema for this | 5 |

## 2. Definitions

| Term | Meaning |
| --- | --- |
| User | A profile (`01-accounts.md` §4.1). An install without a profile has no city: it sees the globe but is not on it and is not counted (S-9). |
| City | The profile's city, chosen from the app's city list when the profile is created (`01-accounts.md` §13 D9). It changes only when the person edits their profile (§13 D11 there). |
| Day | The calendar day in India Standard Time (UTC+05:30), the same for every user, so the whole globe resets at one moment. `dayIst` = `YYYY-MM-DD`. |
| Attendance | The call in 6.1, made once on the first app open of a day (4.2) |
| Live | A user whose last attendance was on today's `dayIst` |
| Counted | Every profile there is, including people who have since uninstalled the app |
| You | The user holding the phone |

### 2.1 The three dots, and how the counts split

Each counted user is drawn exactly once:

| Dot | Colour | Who | Count in a city |
| --- | --- | --- | --- |
| You | Orange, blinking | The user holding the phone | 1, in your own city only |
| Live | Green | Other users whose attendance is marked today | `live` − 1 in your city once your own attendance is marked, else `live` |
| Here today | Blue | Other counted users not marked today | `counted` − `live`, less 1 more in your city while your own attendance is not yet marked |

**Example:** the system counts 1,000 users and 500 of them, including you, opened the app today. The globe draws 1 orange, 499 green and 500 blue. Delhi counts 40 users with 25 live: someone outside Delhi sees a green dot of 25 and a blue dot of 15 there; someone in Delhi who opened the app today sees an orange dot, a green dot of 24 and a blue dot of 15.

## 3. Constants

| Constant | Value |
| --- | --- |
| `SIMRAN_DEFAULT_MINUTES` | 5 (shared with `04-goals.md` §3) |
| `GLOBE_REFRESH_SECONDS` | 120 |
| `GLOBE_SNAPSHOT_SECONDS` | 120 (how old the stored globe may be before a request builds it again) |
| `GLOBE_COUNTED_SECONDS` | 3600 (how long the per-city counted totals are reused; a new profile counts again at once) |
| `GLOBE_CACHE_SECONDS` | 60 (how long a function instance serves the snapshot from memory) |
| `DOT_YOU_RADIUS_PX` / `DOT_MAX_RADIUS_PX` | 4 / 14 (one person is the size of your dot) |
| `DOT_FULL_AT` | 25 people: a dot this full or fuller is the maximum |
| `GLOBE_MAX_ZOOM` | 8 |
| `YOU_BLINK_PERIOD_MS` | 1600 |

## 4. Rules

### 4.1 The sitting

- **SM1.** The sitting's length is `simranMinutes` of the simran goal item in scope today (`04-goals.md` §4.2), else `SIMRAN_DEFAULT_MINUTES`. The begin button shows it before the sitting starts. The Settings length (`settings.simranMinutes`) is removed. **(S-7)**
- **SM1a. Done today (owner, 2026-12-13, option A).** Once a sitting today marked Simran done, the begin button becomes two: a green **Done today** chip (a statement, not tappable) and a kesri **Sit again · {n} min**, which starts another sitting as Begin did. Before, the whole button read Done today ✓ and still started a sitting, so the way to sit again was hidden. **(SM-1)**
- **SM2.** Pause, Resume, End, survival across backgrounding and process death, and what a sitting stopped early records are unchanged and are specified by `04-goals.md` HZ1–HZ4: a sitting of 5 minutes or more marks hazri; it meets a simran goal only at the goal's minutes.
- **SM3.** Attendance and the globe never delay, block or change a sitting.

### 4.2 Attendance (marking the entry)

- **AT1. Once a day.** On the first app start or return to the foreground of a `dayIst`, the app calls `POST /api/v1/presence/attendance` (6.1). On success it saves that day locally (`presence_attendance_v1`, 7) and makes no further attendance call until the day changes.
- **AT2. Only with a profile.** The call is made only in `ProfileLoaded` (`01-accounts.md` §8.3). A profile created later in the day marks attendance at once.
- **AT3. Nothing is sent.** The body is empty. The server finds the profile from the uid (`owners/{uid}`), takes the day from its own clock, and never receives a city: the city is already on the profile.
- **AT4. Fire and forget.** A failed call leaves the local flag unset, so it is retried at the next start or resume that day. It is never shown and never blocks a screen.
- **AT5. City.** The city is set when the profile is created and changes only through Edit profile (`01-accounts.md` §13 D11). Attendance never sends or changes it; the next snapshot shows the person in their new city.

### 4.3 Fetching the globe

- **GB1.** Opening the Simran tab calls `GET /api/v1/presence/globe` (6.2) at once, then every `GLOBE_REFRESH_SECONDS` while the tab is visible, and again on return to the foreground. It stops when the tab is not visible.
- **GB2.** The response is one snapshot for everybody, built by the server when somebody asks for it and the stored one is older than `GLOBE_SNAPSHOT_SECONDS` (5.4), so the call costs the same whether one person or a million are watching, and nothing at all while nobody is (2026-11-09). It is not personalised: the app works out "You" itself (2.1).
- **GB3.** While a fetch fails, the globe keeps the last snapshot it had and shows `globeStale` under the legend once the snapshot is more than 10 minutes old. With no snapshot at all, only your own dot is drawn and the presence line reads `globeOffline`.

### 4.4 Drawing

- **DR1. Your dot** is orange and blinks with period `YOU_BLINK_PERIOD_MS` on your profile city's `lat`/`lon` from `content.db`. It is drawn from the cached profile on the phone, so it shows even offline. Without a profile there is no orange dot (NP1). With reduced motion on, it does not blink.
- **DR2. Live and Here today** are drawn per city from the snapshot, with the counts of 2.1. A count of 0 draws nothing.
- **DR3. Three dots in one city** sit side by side so none hides another: Here today 1.5 radii west of the city's point, Live 1.5 radii east, and You on the point itself, drawn last.
- **DR4. Legend:** `simranLegendYou` (orange), `simranLegendLive` (green), `simranLegendHere` (blue), in that order.
- **DR5. Presence line:** (two figures since 2026-11-09, CT3) `globeLiveCount` with the number of people live today counted the way the dots show them (CT2): the snapshot's total `live`, plus you while the snapshot has not yet caught up with your own mark.
- **DR6. Threads from you** (owner, 2026-10-08; amended 2026-10-17): a thread runs from your dot to every other city on the globe, once per city, green and blue alike. Kesri (`#F2A24E`), 1.2 logical px at 55% opacity, drawn under the dots and over the web of DR7.
- **DR7. The web** (owner, 2026-10-08; amended 2026-10-17 to be drawn with a profile too): every city is connected to the rest, so nobody is left on their own. With a profile, your city is joined by DR6 and left out of the web. The threads join all the dots into one web: the shortest tree that reaches every dot (each dot linked to the web by its shortest great-circle link, Prim's algorithm), plus a thread from each dot to its 2 nearest. Each pair is drawn once, pale blue (`#AACDFF`), 0.9 logical px at 30% opacity. The web is computed when a snapshot arrives, never per frame; with about 184 dots it is under 600 threads.
- **DR8. Arcs and light** (owner, 2026-10-17, as on the website): every thread is a great-circle arc lifted off the surface, highest in the middle, rising more the further apart its ends are (3% of the radius plus 22% × the angle between them ÷ π). A sample is drawn while it faces the viewer or stands clear of the disc, so an arc to the far side climbs over the horizon and goes behind the earth. A point of light runs along every thread, each at its own pace, one lap in about six seconds; none with reduced motion on. The arcs are sampled when the snapshot arrives and only projected per frame.

### 4.4a Without a profile

- **NP1.** Somebody without a profile sees the globe exactly as everybody else does: the snapshot is fetched (4.3) and every green and blue dot drawn, with nobody taken off for themselves, because they are not counted.
- **NP2.** There is no orange dot and no attendance call. The threads are drawn as a web joining all the dots (DR7).
- **NP3.** A banner under the legend reads `globeProfileBanner`. Tapping it opens Profile Setup (`01-accounts.md` §8.5). It is not dismissible, and it goes as soon as a profile exists, at which point the orange dot appears and attendance is marked (AT2).

### 4.5 Dot size

- **SZ1** (owner, 2026-10-17, replacing the size relative to the largest city). Radius in logical pixels = `DOT_YOU_RADIUS_PX` + (`DOT_MAX_RADIUS_PX` − `DOT_YOU_RADIUS_PX`) × √((min(count, `DOT_FULL_AT`) − 1) ÷ (`DOT_FULL_AT` − 1)), rounded to one decimal. One person is the size of your dot; area grows with the people up to 25, and stays at the maximum after that. The size is absolute, so on a quiet day single people are not drawn as large as a crowded city.
- **SZ1a.** Dot sizes are in screen pixels and do not grow with the zoom (ZM1), so zooming in pulls neighbouring cities apart. Every city keeps its own dot at every zoom; nothing is merged (owner, 2026-10-17).
- **SZ2.** A dot on the far side of the globe is not drawn (as now).

### 4.5a Counting you (owner's report, 2026-10-17)

- **CT1.** The server keeps a snapshot for up to `GLOBE_SNAPSHOT_SECONDS`, so for up to that long after your attendance is marked, the snapshot still counts you under Here today. The app keeps the time of its mark (`presence_attendance_at_v1`) and treats the snapshot as counting you live only when it was built at or after that time. Until then you come off your city's blue, not its green; after, off its green. Either way you are drawn once, as the orange dot, and nobody else is taken off. A mark kept before its time was recorded is treated as counted.
- **CT2.** The presence line is the people live today as the dots show them: the snapshot's `live`, plus 1 for you while CT1 says the snapshot has not caught up. Green dots plus your dot always add up to it.
- **CT3 (owner, 2026-11-09, designs 123 and 124).** Beside it, the people **here today** as the blue dots show them: `counted` − `live`, less 1 for you while you have a profile and CT1 says the snapshot still has you in the blue. The blue dots always add up to it. Here today keeps its meaning (S-1): everyone counted who has not opened the app today. At rest the two are figures side by side, live in green and here today in blue, with a rule between (`globeLiveLabel`, `globeHereLabel`; read out as `globeLiveCount` and `globeHereCount`). During a sitting both stay, smaller, either side of the countdown. With no snapshot (GB3) neither is shown. `globeHereTotal` in `lib/features/simran/domain/simran_presence.dart` is the rule.
- **CT4. The count base (owner, 2026-12-08).** Here today carries the base the owner sets on the admin website (`11-admin.md` 4.1a), 100 until it is changed: the server adds it to the snapshot's `counted` as `GET /presence/globe` answers, so here today (`counted` − `live`) is the real figure plus the base. The dots, the cities and the stored snapshot stay real, so the blue dots no longer add up to here today. The same base is added to a live group's listening count (`15-live-sangat.md` LS7c).
- **CT4a. The live base (owner, 2026-12-14).** Live today carries a second number the owner sets on the same card (`11-admin.md` 4.1a), 0 until it is changed: the server adds it to the snapshot's `live` and to its `counted` alike, so live today rises by it and here today (`counted` − `live`) is unchanged. Live groups do not take it. As with CT4, the dots and cities stay real.

### 4.5b Zoom (owner, 2026-10-17)

- **ZM1.** Two fingers pinch the globe in, up to `GLOBE_MAX_ZOOM` × the whole earth, and back out to the whole earth. The zoomed earth is clipped to the globe's square.
- **ZM2.** Two taps on the globe within 300 ms zoom in by 2.5 ×; from the limit, two taps return to the whole earth.
- **ZM3.** While zoomed in, the globe does not turn on its own; one finger still turns it, at a pace that keeps the ground under the finger. Back at the whole earth, it turns on its own again.

### 4.5c A tap on a dot (owner, 2026-10-17)

- **TT1.** A tap on a dot shows a card beside it with the city's name in the app's language and its people: `globeTipYou` in your own city, `globeTipLive` and `globeTipHere` with their counts. Nothing about who anybody is (PV2).
- **TT2.** In your own city you are counted where you are: live once your attendance is marked, here today until then, so the card adds up to the city's people.
- **TT3.** The card goes after 5 seconds, on a tap elsewhere, or when the globe is turned or zoomed.

### 4.7 Counting Waheguru (owner, 2026-12-13)

A tap-to-count for ਵਾਹਿਗੁਰੂ on the Simran tab. The owner chose it from four rounds of designs (project files `simran-tap/`): the pull-up sheet (C), its arch of 108 beads (R2), Count | Week as two tabs in the same space (W2), and today with all time beside it (L2), with "today · N of 108" under the count, not on it. There is no sangat total: the count is the reader's own.

- **NC1.** Under Begin (or Pause and End), a 44 px bar, `naamCountBar` with "N today · M malas" once there is a count. A tap or an upward swipe opens the sheet; the globe and the sitting above it do not move. The sheet opens whether or not a sitting is running.
- **NC2.** Every tap is written to `user.db` (`naam_counts`, ARCHITECTURE §3.6c) as it is made, under the phone's date. There is no Save and no button to close: since 2026-12-13 (NC1a) a down arrow at the top right closes the sheet, as do a swipe down and Back. A tap made before today's row has been read is added to it, not lost.
- **NC1a.** (owner, 2026-12-13, replacing Done) The sheet's top row is Take one back, the Count | Week tabs, and a down arrow (`actionClose`). There is no button at the foot, so the sheet is about 56 px lower.
- **NC3.** A day is the phone's local day. Midnight passing with the sheet open starts the count at 0; yesterday's stays yesterday's.
- **NC4.** A mala is 108. The arch fills one bead a tap; the 108th completes it, the chip at the top left says how many malas today, and the arch starts again. The count itself never resets at 108.
- **NC5.** A second tap within 120 ms is a bounce and is not counted. A touch with two fingers counts nothing.
- **NC6.** Each tap gives a light haptic, and each completed mala a double strong one. The switch at the top right of the pad, a phone with a buzz either side over the word `naamCountVibrateShort`, turns vibration off and on (`naam_haptics_v1`, default on); there is no sound.
- **NC7.** **Take one back** (left of the tabs, NC1a; not on Week) removes the last tap; holding the pad for 600 ms does the same instead of counting. Never below 0.
- **NC8.** Holding Take one back asks `naamCountResetTitle` / `naamCountResetBody` and, on Start again, clears today only. No other day can be changed from the sheet.
- **NC9.** The screen stays on while the sheet is open (`ScreenAwake`, `naamCount`).
- **NC10.** With a profile, every day's count goes in the weekly backup as a `naamCounts` row and comes back with a restore, the later `updatedAt` winning (`10-backup.md`, ARCHITECTURE §6.4). Without a profile it never leaves the phone. Nothing else is sent: no live or sangat total, no count with attendance.
- **NC11.** A count does not plan reminders, verdicts or badges: `setNaamCount` does not call `onChanged`. It is not a sitting and is not a goal item.
- **NC12.** **Week** shows Monday to Sunday of this week: the week's total, its malas, the best day and a bar for each day, today's in kesri. With no count this week it says `naamWeekEmptyTitle` and `naamWeekEmptyBody`.
- **NC13.** **All time** is every day's count added together, beside today's in kesri. On the first day, before any tap, the pad shows the two hints instead.
- **NC14.** The Diary's day page shows a Waheguru card with that day's count and its malas when it is more than 0, and nothing when it is 0.

### 4.6 Privacy

- **PV1.** Attendance stores one more field on the profile, the last day it was marked (`lastSeenDay`, 5.2). No device data and no position finer than the profile's city.
- **PV2.** The snapshot holds city totals only. No uid, profile ID or name ever leaves the server through it.
- **PV3.** Only people who created a profile are on the globe, and they gave their city when they did. The privacy screen and PRD §8 (then §13.1) still change to say that the profile's city is shown on the globe as a count and that the day of the last visit is recorded.

## 5. Server schema (Firestore, `asia-south1`)

> **Moved to [`docs/ARCHITECTURE.md`](../ARCHITECTURE.md) §5.5** on 2026-10-08, word for word, as the one home for schema, storage and APIs. It keeps this file's numbering there ("07-simran §5"), so a reference to this section still finds it.

## 6. API

> **Moved to [`docs/ARCHITECTURE.md`](../ARCHITECTURE.md) §6.2** on 2026-10-08, word for word, as the one home for schema, storage and APIs. It keeps this file's numbering there ("07-simran §6"), so a reference to this section still finds it.

## 7. Local storage on the phone

> **Moved to [`docs/ARCHITECTURE.md`](../ARCHITECTURE.md) §3.9.1** on 2026-10-08, word for word, as the one home for schema, storage and APIs. It keeps this file's numbering there ("07-simran §7"), so a reference to this section still finds it.

## 8. App behaviour

### 8.1 Screen

Unchanged layout (0.2), drawn as designs 88, 89 and 90 (123 and 124 for the two counts). Counting Waheguru is drawn as designs 150 (the sheet on Count), 151 (Week), 153 (an empty week) and 154 (the Diary's day); done today with the counter's bar is design 152 (SM1a). The legend shows the three entries of DR4; the presence line shows DR5; the globe draws DR1–DR3 with the sizes of 4.5, and the threads of DR6.

### 8.2 Strings

| Key | English |
| --- | --- |
| `simranLegendYou` | You (existing) |
| `simranLegendLive` | Live |
| `simranLegendHere` | Here today (existing key, new meaning) **(S-1)** |
| `globeLiveCount` | {count} live today |
| `globeStale` | Last updated {time} |
| `globeOffline` | Can't reach the sangat right now |
| `globeProfileBanner` | Create your profile to see yourself on the globe |
| `simranDoneChip`, `simranSitAgain` | Done today / Sit again · {count} min (SM1a) |
| `naamCountBar` | Count Waheguru (NC1) |
| `naamCountToday` | {count} today |
| `naamCountMalas` | {count, plural, one{1 mala} other{{count} malas}} |
| `naamCountTodayOf` | today · {bead} of 108 |
| `naamCountAllTime` | all time |
| `naamCountHint`, `naamCountHoldHint` | Tap here for each Waheguru / Hold to take one back |
| `naamCountTakeBack`, `naamCountUndoTip` | Take one back / Take one back. Hold to start today again |
| `naamCountReset`, `naamCountResetTitle`, `naamCountResetBody` | Start again / Start today again? / Today's {count} goes back to 0. |
| `naamCountVibrate` | Vibrate on each tap (the switch's tooltip and spoken name) |
| `naamCountVibrateShort` | Vibrate (under the switch, NC6) |
| `naamCountTabCount`, `naamCountTabWeek` | Count / Week |
| `naamWeekTitle`, `naamWeekBest` | This week / best day {day}, {count} |
| `naamWeekEmptyTitle`, `naamWeekEmptyBody` | No counts yet this week / Count a few Waheguru and each day of the week appears here. |
| `naamDiaryTitle`, `naamDiaryWhere` | Waheguru / on the Simran tab |

The Punjabi and Hindi `naamCount*` and `naamWeek*` strings are Claude's draft and want the owner's ear.

## 9. Scenarios

| # | Given | When | Then |
| --- | --- | --- | --- |
| G-1 | No simran goal | Opening Simran | Begin shows 5 minutes |
| G-2 | Simran goal of 11 minutes in scope | Opening Simran | Begin shows 11 minutes |
| G-3 | Profile in Delhi, first open of the day | App starts | One attendance call; the profile's `lastSeenDay` is today; the local flag is set |
| G-4 | Attendance already marked today | App resumed five times | No further calls |
| G-5 | Attendance call failed this morning | App resumed in the afternoon | Called again, because the flag was never set |
| G-6 | No profile | Simran opens | Other users' green and blue dots, uncorrected for self; no orange dot; `globeProfileBanner` shown; no attendance call |
| G-6a | No profile, banner shown | Profile created | Banner gone; orange dot on the chosen city; attendance marked |
| G-7 | 1,000 profiles, 500 marked today including you | Simran opens | 1 orange, 499 green, 500 blue across their cities |
| G-8 | Delhi: 40 profiles, 25 marked today; you are in Amritsar | Simran opens | Delhi shows green 25 and blue 15 |
| G-9 | Delhi: 40 profiles, 25 marked today; you are in Delhi and marked | Simran opens | Delhi shows orange, green 24 and blue 15 |
| G-10 | A user uninstalled the app months ago | Next snapshot | Still counted, in blue |
| G-11 | Simran open | 2 minutes pass | One fetch; dots update |
| G-12 | Simran tab not visible | 10 minutes pass | No fetches |
| G-13 | Offline | Opening Simran | Your dot blinks; last snapshot drawn if one is saved, else `globeOffline`; the sitting works |
| G-14 | 00:00 IST passes | Next snapshot | Everybody not yet marked on the new day moves from green to blue; the next app open marks again |
| G-15 | 20,000 attendances in 5 minutes | — | Each writes only its own profile; the next snapshot counts them |
| G-16 | Reduced motion on | Simran open | Your dot does not blink; nothing else changes |
| G-17 | Profile in Amritsar; dots in Delhi, Southall and Toronto, Toronto on the far side | Simran open | Two threads from Amritsar, to Delhi and Southall; none to Toronto |
| G-18 | No profile; dots in Europe, the Gulf and India | Simran open | One web of threads joining every visible dot; Europe is linked to the Gulf, not left on its own |
| G-19 | The globe is turned by hand | — | The threads turn with it; one whose far end goes over the horizon disappears |
| NC-1 | No count today | The bar is tapped and the pad tapped 3 times, then the down arrow | `naam_counts` holds 3 for today; the bar says 3 today |
| NC-2 | 107 today | One tap | 108; the chip says 1 mala; a double haptic; the arch is empty again |
| NC-3 | 41 today, the sheet open | 00:00 passes and the pad is tapped | Today is 1; yesterday stays 41 |
| NC-4 | 5 today | Two taps 50 ms apart | 6 |
| NC-5 | 5 today | Two fingers touch the pad | Still 5 |
| NC-6 | 5 today | The pad is held, or Take one back tapped | 4 |
| NC-7 | 0 today | Take one back | Still 0 |
| NC-8 | 300 today, 200 yesterday | Take one back held, Start again | Today 0, yesterday 200 |
| NC-9 | A profile, 216 today | The weekly backup runs | The chunk carries `naamCounts` with today's row |
| NC-10 | A new phone with the same profile | Restore | Every backed-up day's count is back; the Diary and Week show them |
| NC-11 | No profile | Taps all week | Nothing is sent |
| NC-12 | A first-time user | Week | `naamWeekEmptyTitle`, no bars |
| NC-13 | 108 on Monday, 216 today (Wednesday) | Week | 324, 3 malas, best day Wed |
| NC-14 | 54 on 10 Dec | That day in the Diary | A Waheguru card with 54 |
| SM-1 | A sitting today marked Simran done | The tab is open | A Done today chip and Sit again · 5 min; only Sit again starts a sitting (SM1a) |

## 10. Acceptance checklist

- [ ] Unit: the count split of 2.1 for you inside and outside a city, live and not live.
- [x] Unit: SZ1 radii: one person is your size, 25 or more the maximum, a quiet day stays small.
- [x] Unit: CT1/CT2 before and after the snapshot catches up with your mark: you drawn once, nobody else lost, the line equal to the dots.
- [x] Widget: ZM1 pinch and its limit, ZM2 double tap in and back out, TT1–TT3 the card and its counts.
- [ ] Widget: DR6 threads to every visible dot, none to the far side. Unit: DR7's web reaches every dot (one connected component) and draws each pair once.
- [ ] Unit: AT1 calls at most once per `dayIst`, sets the flag only on success, and AT2 never calls without a profile.
- [ ] Unit: SM1 length from the goal, else 5.
- [ ] Backend (emulator): attendance statuses and idempotence, and that it leaves `updatedAt` alone; the snapshot counts live and counted correctly across a day change; the first request builds it; a stored one younger than `GLOBE_SNAPSHOT_SECONDS` is served without a build; counted totals are reused within `GLOBE_COUNTED_SECONDS` and taken again when a profile is added.
- [ ] Rules test: clients cannot read or write `profiles` or `presenceSnapshot`.
- [ ] Pipeline: fails when a city has no `state`.
- [ ] Device: two phones in two cities show each other as green within 4 minutes of opening the app.
- [x] Unit and widget: NC2-NC8, NC12, NC13 (`test/features/naam_counter_test.dart`); NC10 (`test/features/backup/backup_test.dart`, `functions/test/unit/time-presence-backup.test.ts`); schema 9 (`test/core/user_db_migration_test.dart`).
- [ ] Device: haptics on each tap and each mala on a real phone.

## 11. Decisions

| # | Question | Decision |
| --- | --- | --- |
| S-1 | Legend labels | **Decided 2026-10-07:** as the owner wrote them. Live (green) is opened the app today; Here today (blue) is everybody else. |
| S-2 | Is the user counted in the green? | **Decided 2026-10-07:** no, one is taken off for yourself (2.1) |
| S-3 | Whose midnight starts "today"? | **Decided 2026-10-07:** India Standard Time for everybody |
| S-4 | Who is counted? | **Decided 2026-10-07:** every profile, including people who have uninstalled the app |
| S-5 | Add a state to each city | **Decided 2026-10-07:** yes (5.1) |
| S-6 | Is the city sent daily? | **Decided 2026-10-07:** no. The city is set when the profile is created and changes only when the profile is updated. The daily call marks attendance only, once, with a local flag (4.2). |
| S-7 | Settings simran length | **Decided 2026-10-07:** removed |
| S-8 | Old "sitting now" and "sat today" | **Decided 2026-10-07:** removed |
| S-9 | Somebody without a profile | **Decided 2026-10-07:** sees everybody else on the globe, has no orange dot, is not counted, and gets a banner to create a profile (4.4a) |
| S-10 | The profile's city comes from the app's list of 92 cities | **Decided 2026-10-07:** yes; somebody whose city is not on it picks the nearest. Cities are added through `tools/content_pipeline/cities.json`. **Amended 2026-12-03** (`01-accounts.md` §5.2): the list is the 92 and every city of 15,000 people or more, a city not on it is typed by hand and drawn at the phone's time zone's point, and the snapshot counts the 92 and every other city a profile names (`cityUse`). |
| S-11 | Connecting lines on the globe | **Decided 2026-10-08:** yes, design 29's threads from your dot to every other (DR6); without a profile, a web joining all the dots (DR7). **Amended 2026-10-17:** the web is drawn with a profile too, and every thread is an arc with light running along it, as on the website (DR8) |
| S-12 | Dot size on a quiet day | **Decided 2026-10-17:** one person is the size of your dot; dots grow up to 25 people (SZ1). It used to be relative to the largest city, so a single person drew at the maximum |
| S-13 | Zoom | **Decided 2026-10-17:** pinch and double tap; every city keeps its own dot at every zoom (ZM1–ZM3, SZ1a) |
| S-14 | A tap on a dot | **Decided 2026-10-17:** a card with the city and its counts (TT1–TT3) |
| S-15 | Blue dot | **Confirmed 2026-10-17:** still everybody ever counted (S-4), not only recent users |
| S-16 | Tap to count Waheguru | **Decided 2026-12-13:** a pull-up sheet under the controls (C), the arch of 108 (R2), Count \| Week (W2), today with all time (L2); Done, not Save (replaced by a down arrow at the top, S-17); kept in the Diary and the weekly backup; no sangat total (4.7) |
| S-17 | How the sheet closes, and what the right-hand icon is | **Decided 2026-12-13:** no button; a down arrow at the top, with Take one back beside the tabs (NC1a). The vibration switch says Vibrate under a phone with a buzz either side (NC6) |

## 12. Out of scope

- The sitting's controls, the recitation and ਵਾਹਿਗੁਰੂ drifting off the globe: unchanged.
- Showing who anybody is, or any position finer than a city.
- Month totals and country counts (design 29) beyond what the snapshot already carries.
- Sangat groups on the globe: the sangat feature document will say whether they appear.
