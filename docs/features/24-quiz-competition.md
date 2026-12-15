# 24 · Quiz competition (Sahibzade Shaheedi Quiz)

Asked for by the owner on 2026-12-08 ("Shaheedi divas is coming and I want
people to play quiz ... a time sensitive quiz"), designed with the owner over
five rounds on 2026-12-08 and 2026-12-09 and **locked on 2026-12-09**. The
design and its boards are in the project's files (`quiz-competition/v2` to
`v6`) and in the design doc "Sahibzade Shaheedi Quiz competition: design
proposal". It sits inside the Gurmat Quiz (`14-quiz.md`) and does not change
it. Schema and API: `ARCHITECTURE.md` §5.13a and §6.7a.

---

## 1. What it is

A competition runs for a fixed run of IST days, one **round** a day. Every
round has the same five questions for everybody, 30 seconds a question, and
**one try**. Ten points a right answer; ties are broken by the total time the
server measured, then by who finished first. There is an overall board and a
board per round, separate from the practice boards, and the practice quiz
carries on as before. The answers are **never shown while it runs**: they
open the day after the last round. Everybody who plays gets a certificate;
the top three get a merit certificate and a prize in kind, which the owner
arranges by email. The owner creates, schedules and watches it on the admin
website.

The first one is the **Sahibzade Shaheedi Quiz**, 21 to 28 December 2026
(6 to 13 Poh 558), with results until 31 December.

## 2. Rules

### The competition

- **QC1. One competition at a time** is shown to the phones: the published one
  whose window (promotion start to results end) is open, else the most recent
  one that ended (as a past competition). A competition is `DRAFT`, `TEST` or
  `PUBLISHED`. A `TEST` one is shown only to profiles whose email the admin
  listed as testers, so it can be played on a phone before it goes live; its
  results can be cleared from the admin website.
- **QC2. Days are IST.** Round *n* is open on its day from 00:00 to 23:59:59
  IST. Phases, from the competition's days: `promo` from the promotion day to
  the day before the start; `live` from the first round's day to the last;
  `results` from the day after the last round to the results-until day;
  `past` after that.
- **QC3. Questions are held on the server.** They are typed or imported on the
  admin website, five a round, each with four options, the answer and an
  explanation. They are never in `content.db`, never sent to a phone with
  their answer before the answers open (QC12), and **no question quotes
  Gurbani** (CLAUDE.md rule 3, as QZ2).

### Playing a round

- **QC4a. Anyone can play; the boards need a profile** (owner, 2026-12-11,
  replacing QC4, "a profile is needed to play"). Without a profile a round is
  played and scored the same way, kept under the install (`u_{uid}`), and
  appears on no board: the result shows the points and where they would
  stand ("Your points would put you at #N") with **Make your Hazri card** to
  put the name on the leaderboard. Today, the quiz page and the competition
  page claim no place for it. The certificate and any prize still need a
  profile. A test competition is still seen only by a profile whose email is
  among its testers (QC1); a tester typed with a comma still matches.
- **QC4b. No answer is drawn over the stage** (owner, 2026-12-13, option C
  of three, `quiz-competition/answer-overlap/` in the project files). The
  first answer used to sit 30 px up over the navy stage, and a tap on that
  half did nothing: the list gave it to the stage. Now the navy ends 22 px
  under the question and the answers start 18 px below it, so every answer
  is whole and takes a tap anywhere on it
  (`test/features/comp_overlap_test.dart`).
- **QC5. One try.** Starting round *n* creates the caller's play for it. A
  second start returns the play where it stands: the question that is still
  open, with the seconds it has left, or the next one; a finished play is
  refused with `COMP_ALREADY_PLAYED`, which the app shows as the round done
  ("Round n done", its points and time), never as a problem (owner,
  2026-12-12). A round can be started only on its day (`COMP_ROUND_CLOSED`
  otherwise).
- **QC5a. A place never costs the points** (2026-12-12). When the server
  cannot count a place (a missing or building `compScores` index answers
  FAILED_PRECONDITION), the place is null and logged as `competition: place
  not counted`; the answer, the result's points and GET /competition still
  answer. Found when the live project ran without `firestore:indexes`
  deployed: the fifth answer, the points and the board all failed and the app
  said "No connection".
- **QC6. One question at a time.** The server sends a question only when the
  one before it is answered or its time is up, and marks when it sent it. An
  answer counts if it arrives within 30 seconds of that, plus a 5 second
  allowance for the network; the time counted is the seconds taken, at most
  30. A late answer, or none, is wrong and counts 30 seconds.
- **QC7. Leaving part-way.** The open question's clock keeps running. On
  coming back, a question whose time is up is counted as unanswered and the
  next one is sent. Questions never sent count as unanswered at 30 seconds
  each, so a play's time on the board is always the time of five questions.
- **QC8. Nothing about right or wrong is shown while the competition runs**:
  after an answer the phone shows only that it is locked in; after the round,
  the points, the total time and the place, never which answers were right.

### The boards

- **QC9. Ranking.** Points (higher first), then total time (lower first),
  then who finished first. The overall board adds every round's points and
  time. A round's board is that round alone.
- **QC10. What the board shows.** The top three on a podium (2 · 1 · 3), the
  player just above and just below you with your row between, and when the
  one above has the same points, how many seconds faster would have put you
  in their place. "See the top 20" opens the list. Names are first name and
  initial, with the city (as QZ28). A board is rebuilt at most once a minute.
  **Since 2026-12-12 it is drawn as C1** (owner, round 8,
  `quiz-competition/v8/r8-1.png` in project files): the header and the
  podium card in the competition's maroon and gold, the round chips gold
  when chosen, gold, silver and bronze medals, a warm cream page (the
  theme's own in dark mode), every row a card of its own, yours edged in
  gold. The everyday quiz's board shares the podium and rows in navy and
  kesri (QZ28, G1); `lib/core/widgets/leaderboard.dart` holds both.

### Answers, results and certificates

- **QC11. Results.** From the day after the last round the boards are final.
  The top three of the overall board are the winners.
- **QC12. Answers open** the day after the last round: every question, its
  answer, its explanation, and with a profile your own choice.
- **QC12a. A review, twice at most** (owner, 2026-12-13): Play's rating
  card after the reader's second round and on results day, never tied to
  points, prizes or the certificate (`18-rate-app.md` RA8).
- **QC13. Certificates** are drawn on the phone from the competition's
  result, 1080 x 1350, and shared as a picture: a certificate of
  participation for everyone who played a round, a certificate of merit for
  the top three. Nothing is sent to make one. Design R2 (owner, 2026-12-11):
  upright and made to look printed: parchment, a rope border, corner
  ornaments, the Hazri mark with HAZRI.ME, "CERTIFICATE / OF PARTICIPATION"
  (or OF MERIT), "This is proudly presented to", the name on a gold line and
  the city, what it was for ("for taking part in" or "for securing 1st place
  in" the competition and year, held on Hazri, in remembrance of the Chaar
  Sahibzade and Mata Gujri Ji), rounds, points and place, the date of issue
  (the answers day once the rounds are over), a gold seal with the
  competition's name round it (the place inside for merit), "For Hazri" under
  a drawn flourish, and a number `HZ-SSQ26-nnnnn` made from the competition
  and the profile (`compCertificateNumber`). The signature line and the site
  are `compCertSignedFor` and `kCompetitionSite`, to change in one place.
- **QC13a. Locked until it is over** (owner, 2026-12-12, design L2,
  `quiz-competition/v8/r8-5.png` in project files). One round played of
  the eight earns the certificate, which then says "1 of 8" with that
  person's place; no round played, no certificate ("You didn't play a round
  of this competition, so there's no certificate this time"). Until the
  phase is `results` (the answers day) the certificate is drawn blurred
  behind a maroon padlock card, "Locked until {answers day}", "Opens after
  the last round" and the eight rounds with the played ones green; under it
  "Your certificate is on its way" and a greyed "Share opens on {date}". So
  every certificate shared carries the final points and place, and a merit
  certificate exists only once the top three are known.
- **QC14. Prizes are in kind** (books, langar seva), never cash, never a lucky
  draw. The competition's page (design P1, owner 2026-12-11) is a maroon
  hero with three figures (before the rounds: starts in, rounds, Top 3; from
  the first round: your points, your place, playing), the prizes as a 2-1-3
  podium (three lines of the admin's prize text go one on each place; fewer
  lines stand above it as written), "Everyone who plays gets a certificate ·
  See ›" once under it, the rounds as a dated timeline (done in green with
  points and time, today's open round with "Play now · Nh left"), How it
  works as six tiles, and Invite family to play at the foot. The owner contacts the winners by email from the admin website's
  results; the app collects no address.

### Where it shows

- **QC15. Today.** While `live`: the hero card (design A1, Shaheedi maroon and
  gold) under the header, with the eight rounds as steps, your place, the
  time left and Play; after playing it shows today's points, your place and
  when the next round opens. While `results`: the card shows the results.
  **Since 2026-12-12 (owner, round 8, H3) it is not a card of its own**:
  Today's header turns maroon for `live` and `results` as it does for
  `promo` (QC17), and the card's contents sit inside it under a thin gold
  rule, so the competition's days are one colour from the first promotion
  day to the end of the results (`quiz-competition/v8/r8-3.png`).
- **QC14a. Noor on the competition page** (owner, 2026-12-15). Noor's
  six-clip tour of this page plays once on its first calm open, and again
  from the gold "?" in the top bar before Invite family; the page scrolls to
  and lights each part as Noor speaks of it. The rules are `22-noor.md` §7.
- **QC16. The Gurmat Quiz page.** While `live` and `results`, the
  competition card (maroon and gold, LIVE NOW and Prizes for top 3 chips, a
  footer "Everyone who plays gets a certificate · See ›") is the page's hero,
  above the practice quizzes. While `past`: a "Past competitions" row.
- **QC17. Promotion.** While `promo`, Today's header itself turns Shaheedi
  maroon (design 1A, owner 2026-12-11) and, under "Welcome, {name}" and the
  date, carries the competition: eyebrow and dates, the title with the four
  flames, a countdown in days and hours, the rounds and "3 prizes", How it
  works (opens the page) and Invite. It replaced the daily sheet and the boxed
  notice (`competition_promo_shown_v1` is no longer kept), and there is no
  separate first-open version.
- **QC17a. Invite family** (design I1, owner 2026-12-11) shares a picture and
  a message. The picture, drawn on the phone at 1080 x 1350, is the challenge
  card: the Hazri mark, "How well do you know the Saka?", the dates, the app
  on a phone, three reasons (Win Sikh history books, A certificate in your
  name, Play with the whole family) and "Free · no ads · no sign-up ·
  hazri.me" over a Google Play badge. It does not count rounds. The message
  (`compInviteMessage`) opens with the Fateh, asks the same question, gives
  the dates, five questions a day, prizes for the top 3 and a certificate for
  all, and ends with the link `kCompetitionLink`, **https://hazri.me/c**,
  Play's listing through a Hosting redirect (owner, 2026-12-15,
  `16-sharing.md` VC15; the certificate's caption too). It was
  https://hazri.me/competition, `public/competition/`, which stays up.
  Needs `firebase deploy --only hosting:public`.
- **QC18. Reminders are local** (02-notifications), so they reach everybody,
  with or without a profile: the competition's schedule is fetched when Hazri
  opens and kept on the phone, and each round day has a reminder at the
  morning time the admin set (07:00 by default) and, if the admin set one, a
  last call at its time when the round is not yet played. They have their own
  switch, "Quiz competition", and channel.
- **QC18a. A missed round is named** (owner, 2026-12-12). A round's morning
  reminder, for somebody who played an earlier round but not the one before
  it, says "You missed round {m}. Round {n} is open till midnight, with {k}
  rounds left." in place of the admin's words. It is planned from the plays
  the phone last heard of, so playing a round re-plans it. The last call is
  unchanged.
- **QC18b. A late joiner is told it is not too late** (owner, 2026-12-12).
  While the rounds run, once round 1 has gone and the reader has played none,
  the competition page's certificate row says "{k} rounds left. Play one to
  earn your certificate." in place of "Everyone who plays gets a
  certificate".

- **QC20. The winners, design W1** (owner, 2026-12-12). From the answers
  day the competition page's header says "Winners announced · {day}" and
  shows the overall top three on the maroon podium in place of the points,
  place and players tiles. A winner with a profile gets a gold card under
  it: "You won 2nd place", the prize (the admin's line for that place, or
  the whole prize text when it is not three lines), "We'll contact you at
  {masked email · masked phone} to send your prize.", Your certificate and
  Check my details (Edit profile). With neither an email nor a phone it asks
  for one. Nothing new is sent: the admin's Results page already lists the
  winners' email and phone. The prizes stay editable on the admin website,
  so a prize decided late needs no new APK.

### Admin

- **QC19. The admin website's Competitions page** creates a competition, sets
  its titles (en, pa, hi), days, promotion day, results-until day, prizes and
  reminder times; edits each round's title and five questions (or imports
  them as tab-separated rows); publishes, sets it to test with testers'
  emails, or back to draft. A published competition's questions can still be
  corrected until its round opens. Live shows the players per round and
  flags plays answered in under two seconds a question; Results lists the
  top twenty with their email and phone for the prize.

## 3. What is sent (PRD §8)

Without a profile, Hazri fetches the competition's schedule with the
anonymous sign-in, like the Vichar list. With a profile, playing sends the
round and each answer, and the first name, initial, city, points and time go
on the competition's boards.

## 4. Scenarios

- Given round 3 is open and I have a profile, when I play it, then I get five
  questions one at a time with a 30-second timer, never see right or wrong,
  and end on my points, my time and my place.
- Given I played round 3 today, when I open it again, then I see my result
  and cannot play it again.
- Given I closed Hazri on question 2 and come back 40 seconds later, then
  question 2 is counted as unanswered and question 3 is shown.
- Given two players with 40 points, when one took 1m 52s and the other 1m 41s,
  then the 1m 41s player ranks higher.
- Given it is 29 December, when I open the competition, then I can read every
  answer and its explanation and make my certificate.
- Given I have no profile, when I tap Play, then I am asked to make my Hazri
  card, and nothing is sent.
- Given the competition is `TEST` with my email as a tester, when I open
  Hazri, then I see it; somebody else does not.
