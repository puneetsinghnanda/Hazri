# 20. Send feedback

Decided and designed with the owner on 2026-12-02, for 1.0.2: PRD 3.1,
"report an issue / feedback", brought forward from Phase 3. Design option C
of three (`design/review/feedback-chosen.png`, drawn by
`tools/design/review_feedback.py`), with name and city left off the screen,
and the admin page without statuses (`design/review/feedback-admin.png`).

## 1. What it is

A screen in the app where anybody writes to the Hazri team: an idea, a
problem, or any message. Submit calls the API, which stores it in Firestore;
the admin website lists every message. **Nothing is mailed anywhere**, and
nothing tells the owner a message arrived except the admin page.

## 2. Rules

- **FB1. Anybody can send**, with or without a profile, from the menu's
  **Send feedback** row (`/feedback`). It is the one place free text the
  reader typed leaves the phone, and only because they pressed Submit
  (PRD 3.1).
- **FB2. The message is the only required field**: at least one character
  after trimming, at most **255**, counted as code points on the phone and
  the server alike. Flutter's own length limit counts a Gurmukhi letter and
  its vowel sign as one and would let through a message the server refuses,
  so the screen uses its own limit (`_RuneLimit`); the counter reads
  "118 / 255". Submit is disabled while the message is empty.
- **FB3. Email or phone, optional**: one field, filled from the profile's
  email (or its phone if it has no email) and free to change or clear, with
  "Only if you would like a reply." The server keeps it if it looks like an
  email or a phone number (6 or more digits) and at most 100 characters;
  otherwise `400 VALIDATION_ERROR` on `contact`, shown under the field.
- **FB4. Name and city are never on the screen and never in the request.**
  The server takes them, and the profile id, from the caller's profile; with
  no profile they are stored as null, and the admin page says No profile. A
  `name` or `cityId` in the body is ignored.
- **FB5. With the message**: the kind (`idea`, `problem`, `message`; An
  idea, Not working, A message, the first picked at the start), Hazri's
  version ("1.0.2 (350)"), the phone's make, model and Android version
  ("Google Pixel 7, Android 15", from `app.hazri/system` `deviceModel`) and
  the app's language.
- **FB6. Five messages an install, an IST day.** The sixth answers
  `429 RATE_LIMITED` until 00:00 IST, and the screen says "You have sent
  five messages today. You can send more tomorrow." (`feedbackQuota/{uid}`).
- **FB7. After Submit**: Thank you, "Your message has reached the Hazri
  team. Every message is read.", with Back to Today and Send another (which
  empties the message and keeps the contact). No connection says so, and the
  message stays in the box to send again (CLAUDE.md rule 8).
- **FB8. Privacy.** The app's privacy page has **If you send feedback**; the
  website's `/privacy` says the same; Play's Data safety form declares
  *Messages: other in-app messages* and *Contact info: email address, phone
  number* (optional, collected, not shared). They change together (PRD §8.3).
- **FB9. The admin page** (`11-admin.md` 4.6): every message newest first,
  100 at a time with Load more, the count, a filter by kind and a search over
  what is loaded; each row the time sent, the name and city (or No profile),
  the email or phone, the kind, the message, and the version, phone and
  language. No status and no actions (owner, 2026-12-02).

## 3. Scenarios

| # | Given | When | Then |
| --- | --- | --- | --- |
| FB-a | A profile with an email | Send feedback opens | Email or phone shows the email (FB3) |
| FB-b | Any reader | They pick Not working, type a message and Submit | The request carries `problem`, the trimmed message, the contact, version, phone and language, and no name or city; Thank you shows (FB4, FB5, FB7) |
| FB-c | No profile | A message is sent | It is stored with name, city and profile id null (FB1, FB4) |
| FB-d | Gurmukhi typed | 400 code points are entered | At most 255 stay in the box (FB2) |
| FB-e | Five sent today | A sixth is sent | 429, and the reader is told to send more tomorrow; after 00:00 IST it goes (FB6) |
| FB-f | A contact that is neither | Submit | The field says Enter an email or a phone number (FB3) |
| FB-g | Two messages | The admin page opens | The newer first, with its kind, phone and time (FB9) |

`test/features/feedback_test.dart` (FB-a, b, d, e, f, at the screen against a
fake server), `functions/test/unit/feedback.test.ts` (the validator, the
IST reset, the HTTP rules) and `functions/test/emulator/feedback.test.ts`
(FB-b, c, e, g against the Firestore emulator). The 255 limit and the daily
limit were each watched failing with their guard broken.

## 4. Done by hand

- `firebase deploy --only functions` (the endpoint) and
  `npm --prefix admin run build && firebase deploy --only hosting:admin`
  (the page), before an APK with the screen reaches anybody.
- **Deleting an account by hand** (`01-accounts.md` §12) also deletes the
  `feedback` documents with its `profileId`, as the website's `/privacy` says.
- Play Console -> Data safety (FB8), and `firebase deploy --only
  hosting:public` for the website's `/privacy` when 1.0.2 is released.
