# 18 · Rate the app

**Decided and built 2026-11-29** (1.0.0). PRD §2.3 item 3.4
("Rate the app. Play's In-App Review API, never on the way out of a failure
or after a report, plus a plain row in the menu"). The owner set when it
asks the same day: **on every seventh day of hazri, 7, 14, 21, 28 and so
on**, and **not again once a review is written**, and then **stop after 4 asks**.

---

## 1. What Google allows, and what it does not tell us

The card is **Google Play's own rating card** (the In-App Review API, Play
Core's `review` library called from `PlayCore.kt`, channel `app.hazri/play`): stars and an optional comment, shown over Hazri,
sent to Play, never to Hazri. Three things Google decides, not Hazri:

1. **Whether the card actually shows.** Play keeps a quota per person, "time
   bound", and says calling it more than once in a short period ("less than a
   month") "might not always display a dialog". Asking is a request.
2. **Hazri is never told whether a review was written**, or even whether the
   card showed. Google's own words: *"The API doesn't indicate whether the
   user reviewed or not, or even whether the review dialog was shown."* No app
   can know this; it is deliberate.
3. **No questions before it.** Google forbids asking "Do you like the app?"
   or "Would you rate us 5 stars?" before or around the card, and forbids a
   button that calls the card (the quota can make it do nothing). A button
   must open the Play Store page instead.

So **"stop once a review is written" cannot be known directly.** RA4 is the
nearest honest rule: stop after a fixed number of asks, and stop at once if
the person goes to Play from Hazri's own Rate row.

## 2. Rules

- **RA1. When it asks.** On the day the person's **hazri count** reaches a
  multiple of 7 (7, 14, 21, 28, ...), the count of `12-badges.md`: distinct
  days with hazri (`04-goals.md` HZ1), from `user.db`, never stored. Once per
  milestone (`rate_asked_at_v1` holds the last count asked at).
- **RA2. At a calm moment.** After the hazri of that day is marked, the next
  time Today is showing, and never while a recitation plays, a Simran or live
  sitting runs, a quiz is open, or another sheet (a badge, the goal met) is
  on screen; it waits for that sheet to close. Never on the way out of a
  failure, a report or an error (PRD §2.3).
- **RA3. Nothing before it.** No Hazri question, banner or star rating before
  the card; Play's card is the whole thing (Google's rule, §1.3).
- **RA4. When it stops.** After **4 asks** (days 7, 14, 21 and 28 for most
  people), Hazri never asks again by itself. It also stops for good the
  moment the person taps **Rate Hazri on Play Store** in the menu (RA5), since
  that is the one sign Hazri can see that they went to review. (Play's quota
  also keeps the card from showing often; several asks a month apart are
  what Google expects.)
- **RA5. A Rate row, always there.** Menu: **Rate Hazri on Play Store**, opening
  Hazri's page on the Play Store (not the card, §1.3). Tapping it sets
  `rate_done_v1` (RA4).
- **RA6. Only from Google Play.** On an install from GitHub's APK neither the
  card nor the row shows.
- **RA8. The quiz competition (owner, 2026-12-13).** Two more moments, once
  each per competition: after the reader's **second round** (back on the
  competition page with nothing over it and nothing playing), and on the
  first look at the competition page **once the answers are out** (results
  day; with at least one round played). A results ask also covers a round-2
  ask not yet made. They are apart from the four hazri asks (RA4), stop for
  good after the Rate row (RA5), and only on a Play install (RA6). Never
  tied to points, prizes or the certificate, and nothing before Play's card
  (RA3): Google's rule.
- **RA7. Never a notification**, never a badge, never points (PRD §1.3).

## 3. Strings

| Key | English |
|---|---|
| `menuRate` | Rate Hazri on Play Store |

The card's own words are Play's, in the phone's language.

## 4. Storage

`rate_asked_at_v1` (the hazri count last asked at), `rate_asks_v1` (how many
asks, up to 4) and `rate_done_v1` (true after the Rate row) and `rate_comp_asked_v1` (the
competition moments asked, `<compId>:round2` and `<compId>:results`, RA8). On the phone
only; ARCHITECTURE §3.9.4.

## 5. Scenarios

| # | Given | When | Then |
|---|---|---|---|
| RA-1 | 6 hazri days | Japji Sahib finished on the 7th day | Play's card is asked for the next time Today shows |
| RA-2 | RA-1 during a recitation | The 7th day's hazri marked mid-paath | Asked only once the recitation stops and Today shows |
| RA-3 | Asked at 7 | Hazri on days 8 to 13 | Not asked |
| RA-4 | Asked at 7, 14, 21, 28 | 35th hazri day | Not asked again (RA4) |
| RA-5 | Tapped Rate Hazri on Play Store after day 7 | 14th hazri day | Not asked (RA4) |
| RA-6 | A badge sheet shows on the 7th day | — | The card is asked for after the sheet closes |
| RA-7 | Installed from the APK | 7th hazri day | Nothing; no Rate row |
| RA-8 | Asked at 7 and Play's quota hides the card | — | Nothing shows; it counts as an ask |
| RA-9 | A competition is live | The reader finishes round 2 and is back on its page | Play's card is asked for, once (RA8) |
| RA-10 | Asked after round 2 | Results day, the page opened | Asked once more; never again for that competition |
| RA-11 | Played one round only | Results day, the page opened | Asked once |
| RA-12 | Tapped Rate Hazri on Play Store | Round 2 finished | Not asked (RA5) |

## 6. Decided

| # | Question | Answer |
|---|---|---|
| RA-a | Stop after 4 asks, or ask every 7th day forever | **4 asks** (owner, 2026-11-29) |
| RA-b | Where the Rate row sits in the menu | After Badges (design 112) |

## 7. Testing

`test/features/play_test.dart` with a fake `PlayStore` (RA1, RA2, RA4, RA5,
RA6), watched failing with the cap at 5; `test/widget/saakhi_screens_test.dart`
holds the row to Play installs and after Badges. The card itself is seen once
by hand on a Play install.
