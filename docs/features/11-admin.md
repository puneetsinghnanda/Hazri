# 11. Admin website

Written 2026-10-07 with Puneet Singh Nanda. The admin tools are a separate
website, not part of the app (owner, 2026-10-07). It is used by one person,
the owner.

## 0. Implementation directive (mandatory, read first)

1. **No inference.** Every page, action and check comes from this document.
2. **The server decides who is admin.** The website never decides it, and hiding a button is not security. Every admin endpoint checks the caller (2).
3. **The app's rules are unchanged.** The app still has no sign-in screen and no password. Google sign-in exists only on this website and only for the admin email.
4. **No third-party analytics or tracking.** Every number comes from Hazri's own Firestore data.
5. **Stop on ambiguity.** If anything required is missing or contradictory, stop and ask the developer.

## 1. What it is for

| Req # | Requirement (owner, 2026-10-07) | Where |
| --- | --- | --- |
| AD1 | Set up and run the built-in Sangat groups | 4.2 |
| AD2 | Act on reported groups: disable or delete | 4.3 |
| AD3 | Raise a person's limit of active custom groups when they ask support | 4.4 |
| AD5 | Add a person by hand: name and city required, email and phone optional (owner, 2026-12-03) | 4.4a |
| AD6 | The cities people typed by hand, with how many name each (owner, 2026-12-03) | 4.4b |
| AD7 | Add people to, and remove them from, built-in and custom groups (owner, 2026-12-05) | 4.3a |
| AD4 | See analytics, such as how many people opened the app today | 4.1 |
| AD8 | Every statistic the stored data allows beyond the dashboard, without collecting anything new about anybody (owner, 2026-12-16) | 4.9 |

## 2. Access

- **AC1.** The website is a separate Firebase Hosting site in the same project, `hazri-admin-d4b72.web.app`, and since 2026-11-19 also **`admin.hazri.me`** (a custom domain on that site, `docs/domain-setup.md` §4a; the API allows both origins). Nothing links to it from the app or the public site.
- **AC2.** Sign-in is Firebase Authentication with the **Google** provider, on the website only.
- **AC3.** Every request to `/api/v1/admin/*` carries the ID token. The `api` function accepts it only when all of these hold: the token is valid; `firebase.sign_in_provider` is `google.com`; `email_verified` is true; and `email` equals `ADMIN_EMAIL` in `functions/src/config.ts`, which is `puneetsingh1802@gmail.com`. Otherwise `403 NOT_ADMIN`.
- **AC4.** Any other Google account that signs in sees `adminNotAllowed` and can do nothing.
- **AC5.** Every admin action that changes data writes `adminAudit/{autoId}` `{ action, target, before, after, at }`.

## 3. Build

> **Moved to [`docs/ARCHITECTURE.md`](../ARCHITECTURE.md) §8.5** on 2026-10-08, word for word, as the one home for schema, storage and APIs. It keeps this file's numbering there ("11-admin §3"), so a reference to this section still finds it.

## 4. Pages

### 4.1 Dashboard

| Figure | Source |
| --- | --- |
| Opened the app today | Profiles whose `lastSeenDay` is today, IST (`07-simran.md` §5.2); the globe's live count |
| Total profiles | Count of `profiles` |
| New profiles per day, last 30 days | `profiles.createdAt`, by IST day |
| Active custom groups | `groups` with `kind` `CUSTOM` and `status` `ACTIVE` |
| Built-in groups | Each with member count, current goal, total and percentage |
| Sangat paath today | Contributions counted today (IST) across all groups |

### 4.1a The count base (owner, 2026-12-08)

A card on the dashboard, **Count base**: one whole number, 0 to 100,000, and
Save. It is added to every live group's listening count
(`15-live-sangat.md` LS7c) and to the Simran tab's here today
(`07-simran.md` CT4) on every phone, so the owner can raise it from time to
time without a release. Until it is saved the server uses 100. Kept in
`appConfig/counts` (ARCHITECTURE §5.17), written to `adminAudit` like every
change; each server instance reads it at most once a minute, so phones see a
new value within about two minutes. The dashboard's own figures stay real.

Since 2026-12-14 (owner) the card has a second number, **Simran's live
today**, 0 to 100,000, 0 until it is saved: the live base of
`07-simran.md` CT4a. Both are saved together; a save that leaves the live
base out keeps the stored one.
| Open reports | `groupReports` with `status` `OPEN` |

Figures are counted with `count()` aggregations when the page opens and when the admin presses Refresh. Nothing polls.

### 4.2 Built-in groups

- List of built-in groups with status, member count and current goal.
- **Create** and **Edit**: names in English, Punjabi and Hindi (each 1–64 characters); the goal template: one list, the banis of `content.db` (served by the API) and **Naam Simran**, which counts minutes (`08-sangat.md` SG-1); target (1–1,000,000: paath, or minutes for Naam Simran); length in days (1–365).
- **Start** creates the first goal from today (IST). Editing the template applies to the running goal as well as every later one (owner, 2026-10-18): the running goal takes the new target and length -- its end day becomes start day + length − 1, and never earlier than today -- and keeps its start day, its total and its bani, because the total was counted in that bani; a new bani or Naam Simran starts with the next goal. A target at or below the total completes the goal at the next count (§7.14), and BI4 starts the next one.
- **History**: past goals with dates, total, target and member count.
- **Disable / enable**: a disabled built-in group disappears from the app; it keeps its data.

### 4.3 Reports

- Open reports first: group name and ID, kind, reason, note, number of reports for that group, and when.
- Actions on the group: **Disable** (hidden from members, invite stops working, data kept), **Enable**, **Delete** (removes the group, its goals, members and contributions' group links; asks to type the group name to confirm), **Dismiss** the report.
- The group's page shows its name, creator's member key, member count, goal and total, so the admin can judge.

### 4.3a A group's members (owner, 2026-12-05)

- The **Groups** page (was Built-in groups) lists the built-in groups and, under them, every custom group, 50 at a time with *Show more*; each opens the group's page, as a reported group does.
- The group's page has a **Members** card: every member row, names first as in the app (VS4), 50 at a time, with role, status (active, left, removed), the day they joined and what they did toward the current goal. **Remove** on an active row (not a custom group's creator, CG9) asks first, then does what the creator's Remove does (MB4): the row shows as removed, their contributions stay, and the group leaves their My groups.
- **Add a person**, while the group is active: type a name or an email and Search (`GET /people/search?q=`: an email is looked up in the index; a name of two letters or more matches any profile's name, accents and case aside, 20 at most, reading every profile, which is fine for a page only the admin opens). **Add** puts that person in the group as a join would: they see it in My groups, their paath counts in it from that day (CT2), with no invite and nothing sent to them. Only people with a profile can be added; somebody without one can be added on People first (4.4a). A custom group still has its member limit (`GROUP_FULL`); an ended or disabled group takes nobody.
- **Delete…** on the group's page (4.3) works on a custom group with members in it, as on any group (owner, 2026-12-06: the admin removes a custom group); now that custom groups are listed, every one can be reached.
- `adminAudit` records `ADD_MEMBER` and `REMOVE_MEMBER` with the name. `functions/test/emulator/sangat.test.ts` ("admin adds and removes people").

### 4.4 People

- Look up a profile by email.
- Shows name, city, email verified, created, last seen day, active custom groups and their limit.
- **Set group limit** to a number from 5 to 100. Stored in `groupLimits/{profileId}` (`08-sangat.md` §6.5).
- **Delete** (owner, 2026-12-02, on build 354: "for duplicate and non-active users"), on every row of Everyone registered and on a looked-up profile as *Delete this person*. A confirmation names them and says it cannot be undone. `DELETE /people/{profileId}` (`functions/src/profile/delete.ts`) removes everything held about them: the profile and its backups, `owners/{uid}` (while it still names the profile), its `emailIndex` entries, its group rows (an active one counts the group one fewer), `memberships`, `contributions` and `contributionCaps`, `badgeFacts`, `quizPlayers` and `quizScores` (the boards drop them at their next rebuild), `groupLimits`, `fcmTokens`, its live-group member and listening rows, its announcement opens, the live recordings it was counted for (`liveAudio/*/versions/*/phones`), its `verificationTokens` and its `feedback`. What it counted into a group's total or the sangat's minutes stays, as when somebody leaves a group (CT6). A custom group it started stays for its other members. Its quiz sessions carry no name and expire after 30 days. The install that owned it has no profile afterwards and may make a new one; the phone's own diary is not touched. `adminAudit` keeps the name and the counts removed, not the data. `functions/test/emulator/delete-profile.test.ts`.
- **Everyone registered** (owner, 2026-11-19): every profile, newest first, 50 at a time with *Load 50 more*, and how many in all: name, city, email with whether it is confirmed, phone, joined, the last day the app was opened, and the groups they are in. `GET /people/all?after=<profileId>`. Full details, because only the admin's Google account can open the page (AC2).

### 4.4a Add a person (owner, 2026-12-03)

- An **Add a person** card at the top of People: **Name** and **City** are required (the owner's choice, as in the app), **Email** and **Phone** optional. The city is searched as you type over the app's own list, the 92 and every city of 15,000 people or more (`GET /cities?q=`, a word of the name, accents or not, the 92 first then by population, 30 at most, shown as "São Paulo, BR"); or, ticking *The city is not in the list*, its name typed by hand with a time zone (Asia/Kolkata by default) where it shows on the globe (`01-accounts.md` §5.2). Since 2026-12-03 a person added here in any of those cities is on the globe.
- `POST /people` validates exactly as the app's POST /profile does (`validateProfileInput`): a name, a known city, and an email only if it is a real address. An email somebody already has answers `409 EMAIL_EXISTS`, shown under the field.
- **Nothing is sent to the person** and no install owns the profile (`ownerUid` = `admin_{profileId}`, no `owners` document; ARCHITECTURE §5.4). The owner chose that the profile need not reach a phone. With an email it is indexed as any other, so the email stays unique, and if the person later sets Hazri up with that email the app finds it taken and offers **Bring back your profile** (the restore link, `01-accounts.md` §8.8), which moves this profile onto their phone.
- Everyone registered shows it like any profile, with *· added here* beside the name, and **Delete** works on it the same way. `adminAudit` records `ADD_PROFILE` with the name and city, and whether an email and phone were given.
- `functions/test/emulator/add-person.test.ts` (required fields, no owner and no mail, duplicate email, the restore, delete, admin only); the duplicate check was watched failing with its guard removed.

### 4.4b Typed cities (owner, 2026-12-03)

- A **Typed cities** card on People: every city somebody typed by hand because the list did not have it (`01-accounts.md` §5.2), as typed (one spelling per city and zone, the first written with capitals), its country, its time zone and how many people name it, most first (`GET /people/typed-cities`), so a city typed often can be added to the list. Everyone registered shows a typed city by its typed name (`city` in `/people/all`).
- `functions/test/emulator/world-cities.test.ts`.

### 4.5 Announcements (owner, 2026-11-19)

- An editor with a tab per language (Punjabi, Hindi, English): Title, Notification text and Full message, each with its count against its limit (`02-notifications.md` AN2), and a toolbar for the message: Bold, Italic, List, Link.
- A preview beside it: the notification as it shows on a phone, and the message as it opens in the app, in the language of the tab.
- How many it reaches now, by language, and how many switched announcements off.
- **Send a test first**: an email box (remembered on that computer) and *Send test in {language}*, which sends only to that profile (`02-notifications.md` AN10); the message stays in the editor.
- **Send to everyone** asks "Send ... to N people now?" (naming any language left empty) and sends at once; there is no scheduling and no taking back.
- **Sent**: every announcement with delivered, failed and opened (and the share), and **Who opened**: name, city and when.

### 4.6 Feedback (owner, 2026-12-02, `20-feedback.md` FB9)

- Every message sent from the app's Send feedback screen, newest first, 100 at a time with **Load 100 more**, and the count.
- A filter by kind (An idea, Not working, A message) and a search over the message, name, city, email or phone and phone model of what is loaded.
- Each row: when it was sent; the name and city from the sender's profile, or No profile; the email or phone they gave; the kind; the message; Hazri's version, the phone and the app language.
- No status and no actions.

### 4.7 Live audio (owner, 2026-12-03, `21-live-audio.md` LA13, LA14)

- One card per live group (Naam Simran, Mool Mantar, Chaupai Sahib), saying what phones play now: the recording in the app, or version N.
- **Upload**: an MP3 or WAV of 10 MB at most, 20 seconds to 15 minutes. It shows as Converting… (the page looks again every four seconds) and then as a **Draft** with a player that loops the converted file, or with why it failed.
- **Publish** (with a confirmation) makes a draft, or a replaced version whose file is still kept, what phones play. **Remove: back to the app's recording** sends every phone back to the bundled one. **Delete** removes a draft or a failed upload.
- Each published or replaced version shows **Downloaded: N** (phones with a profile that downloaded and checked it), and for the one playing now, the figure by day for its last two weeks.
- Beside Upload: "Upload only a recording you have the right to share. Nothing is generated or changed but its loudness and the fade at the repeat."

### 4.8 Competitions (owner, 2026-12-09, `24-quiz-competition.md` QC19)

- A list of competitions, and **New** pre-filled with the Sahibzade Shaheedi Quiz (eight rounds, 21-28 Dec, promotion from 15 Dec, results to 31 Dec, reminders 07:00 and 21:00).
- Tabs: **Details** (names in three languages, prizes, days, round titles and reminder words), **Questions** (five a round; paste rows from a sheet: round, question, A, B, C, D, answer, explanation), **Publish** (Draft, Test with the testers' emails, Published), **Live** (players per round, fast plays flagged) and **Results** (top 20 with email and phone for the prizes; Clear results for a test).
- A round's questions cannot change once it has opened in a published competition.

### 4.9 Statistics (owner, 2026-12-16)

A **Statistics** page after Dashboard, with four tabs, each counted by the server when the tab opens or Refresh is pressed (`GET /stats/{people|sangat|quiz|live}`), never polled. It reads only what Hazri already holds for the app's own features; **it never reads the weekly backups** (`profiles/*/backupWeeks` and the rest), because the privacy screen says they are kept so a restore can bring the diary back, and nothing else. Live figures are the real counts, without the count base (4.1a).

- **ST1. People.** *Installs*, from Firebase Auth's anonymous sign-ins (one per install that ever reached the server; the admin's Google account left out): total, with a profile (`count()` of `owners`) and without, used today, in 7 and in 30 days (by the sign-in's last refresh, which happens while Hazri is in use), new per day for 30 days. An uninstalled phone stays counted. *Profiles*: total, opened today, active in 7 and 30 days, gone quiet (last seen over 30 days ago), never seen; gave an email, confirmed it, gave a phone, added by hand. *Do people come back?*: for each of the last eight weeks (Monday to Sunday, IST), the profiles made that week and how many were seen in the last 7 days. *Opened the app, day by day* and a table of each day, from `statsDaily` (ST5). *Where people are*: outside India, countries and the top 20 cities by profile city. *Phones*: app language and time zones from `fcmTokens`, and how many switched announcements off.
- **ST2. Sangat**, the last 30 days of `contributions`, which only group members send: paath and Naam Simran minutes per day, members who sent any, paath by bani, how it was done (read, listened, Diary, timer), and the hour of day on the member's own phone (`fcmTokens.tz`; IST where unknown). Retracted paath is left out. *Custom groups*: made, active, made per day, size of the active ones, and their goals reached, run out of days and running. *Busiest cities in each group*: active members by city for every built-in group and the ten largest active custom groups. Joins by link and by code cannot be told apart: both send the same code.
- **ST3. Quiz.** The last 30 days of `quizSessions` (all that are kept; played with a profile only): quizzes and players per day, how many days each player played, topics with their average points, the hardest and the easiest questions (of those asked five times or more, with the question's text from `content/source/quiz/`), and all-time players, quizzes and points from `quizPlayers`. *Competition* (the published one running now, else the newest, or one chosen): players with and without a profile, round by round the players, finished plays and how many had played round 1, how many rounds each player played, and each question's share answered right and average time.
- **ST4. Live**, per live group: listened in the last 24 hours, members, minutes today and this month, minutes per day (30) and per month (6) from `liveMinutes`, the last day's listeners by city, and joins per day.
- **ST5. The daily figure.** "Opened the app" keeps only each person's last day, so it has no history. The scheduled Function `statsDaily` writes `statsDaily/{day}` at 23:55 IST: opened, profiles, new profiles, installs, installs used that day and new installs, Sangat paath, quizzes started and live minutes. Numbers only, about nobody; the history starts on the first night after the deploy, and days before it cannot be recovered.
- **ST6. Cost.** A tab reads its rows once: People every profile and phone token, Sangat 30 days of contributions and every active member row, Quiz 30 days of sessions and one competition's plays, Live 36 periods of 10 shards per group. At Hazri's size that is a few thousand reads an open; nothing runs while nobody looks but the one nightly write.
- `functions/test/unit/stats.test.ts` (the arithmetic), `functions/test/emulator/stats.test.ts` (each tab and the daily figure from real API calls, admin only).

## 5. API

> **Moved to [`docs/ARCHITECTURE.md`](../ARCHITECTURE.md) §6.6** on 2026-10-08, word for word, as the one home for schema, storage and APIs. It keeps this file's numbering there ("11-admin §5"), so a reference to this section still finds it.

## 6. Strings

| Key | English |
| --- | --- |
| `adminNotAllowed` | This account cannot use Hazri admin. |

## 7. Scenarios

| # | Given | When | Then |
| --- | --- | --- | --- |
| AW-1 | Signed in as the admin email | Dashboard | Figures shown |
| AW-2 | Signed in with another Google account | Any page | `adminNotAllowed`; every API call returns `403` |
| AW-3 | A crafted request with an anonymous app token | `/api/v1/admin/dashboard` | `403 NOT_ADMIN` |
| AW-4 | Admin creates Amrit Vela Sangat, Japji Sahib, 100,000, 30 days, and starts it | — | It appears in the app's built-in list |
| AW-5 | Admin edits its target or length during a goal | — | The running goal shows the new target and end day at once, with its total and bani unchanged; the next goal uses the whole template |
| AW-6 | A group reported three times | Admin disables it | Hidden in the app; audit row written |
| AW-7 | Support request to raise a limit | Admin sets 10 | That person can have 10 active custom groups |

## 8. Acceptance

- [ ] Backend (emulator): every endpoint refuses non-admin tokens, including an anonymous token, a Google token with an unverified email, and a password-provider token with the admin email.
- [ ] Every changing action writes an audit row.
- [ ] Manual: sign in, create and start a built-in group, see it in the app.

## 9. Out of scope

- Any admin feature inside the mobile app.
- More than one admin, or roles.
- Editing users' goals, diaries or profiles beyond the group limit.
- Scheduling an announcement, sending to some people only, or pictures in one.
- Sending notifications or emails from the website.

- **Captions** (owner, 2026-12-08, `23-live-captions.md`): every version with a recording has a Captions link to its own page: the words pasted or loaded from a .txt or .lrc, Tap to time, each time typed, nudged ±0.1 s, set to now or played from, Shift lines, the style (size, colour, font, weight, how a line arrives, band, place, next line, glow, and four ready looks), a phone-sized preview of the live page with the group's own scene moving, driven by the player, Save, and Done (publish the draft with its captions, or send new captions for the version playing). Every Gurmukhi line is marked ✓, ✗ or — against the app's bani text (LC1).
