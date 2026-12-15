# Vichar content (the library)

The Vichar library — articles, Gurdwaras, the Guru Sahibans, the banis and
the Sikh days — is **not in the app**. The app ships the shell; every word
comes from Firestore and is corrected in one place. That is deliberate and it
is the same rule CLAUDE.md rule 3 applies to Gurbani: nothing about Sikhi is
written in Dart, generated, or paraphrased into the build.

It follows that the library needs a connection the first time it is opened;
after that the last copy is kept on the phone (below). With nothing published
it is empty and says so rather than pretending.

## The four chips (owner, 2026-10-19)

The screen has four chips (drawn as four picture tiles in one row since
2026-11-09, design 122) and no others: **Sikh days**, **Gurdwaras**, **Guru
Sahibans**, **Banis**, in that order. Sikh days is selected when the screen
opens and lists **every** entry, because every story page is a day in the
calendar. Each of the others lists the entries tagged with it (`tags`), or,
for an entry with no tags, whose `kind` it is. There is no "All" chip and no
"Articles" chip; `article` survives only as the label of an entry that names
no topic. Within a chip, the days still to come are listed first, soonest
first, then the days already past, then anything without a date, by title.
Design 46 shows the older six chips; this file wins.

## Library (owner, 2026-11-09, design 122)

Option 1, from the owner's mock-up; replaces design 43. The header carries
Harmandir Sahib at dawn fading into the page and ੴ in saffron, then the
search box, then the four topics as tiles in one row: Sikh days (calendar
icon), Gurdwaras (the dawn picture), Guru Sahibans (the palki), Banis (book
icon); the selected one is saffron. Every entry is an **article card**: its
kind and the date it is about (the next one, or the last when all are past)
as a pill, the headline, three lines of the summary, the minutes to read with
a book icon, and a picture on the right.

The pictures are five, bundled in `assets/vichar/` from the owner's images
and shared by the kind of day (`label`), never fetched (PRD §8):

| `label` | Picture |
|---|---|
| Masya, Puranmashi, Sangrand | `night` — Harmandir Sahib under the moon |
| Gurgaddi of Sri Guru Granth Sahib Ji (`id` contains `granth`) | `palki` |
| Prakash Purab, Joti Jot, any other Gurgaddi | `guru-light` — the figure with light where the face would be |
| Shaheedi, Day in history | `shaheed` |
| anything else | `dawn` |

`vicharPictureFor` in `lib/features/library/domain/vichar_picture.dart` is the
rule, tested in `test/features/vichar_picture_test.dart`.

**Since 2026-11-30 every story has a picture of its own** (the
owner's 39 pictures, `assets/vichar/stories/`, built from the masters by
`tools/vichar/build_story_pictures.py`, which trims their white rounded
corners, reading how far each reaches in, and takes the centred square).
`storyPictures` maps a story's slug to its picture and `vicharPictureAssetFor`
uses it, falling back to the table above. Every Guru is shown with light
where the face would be. The June 1984 stories and the four people the owner
was asked about show Sri Akal Takht Sahib, a place rather than a portrait.
Sri Guru Granth Sahib Ji's two days show the Saroop in the palki (the
owner's picture; its open pages are illegible script, not Gurbani). A new story without a
picture fails the test until it is given one. The app's squares are built
from the owner's 800 px masters (at most 600 px), and **the website's story
pages show the same pictures** from the 1200 px masters
(`public/img/stories/`, with a 1200 x 630 crop in `og/` as each page's link
preview), in place of the Wikimedia photographs; a story the list does not
name keeps its Commons photo. Which story uses which picture is
`tools/vichar/story_pictures.json`, read by `tools/site/articles.py` and held
equal to the app's `storyPictures` by the test.
Larger ones replace them by running the script again.

## Where entries come from

**The website's story pages** (since 2026-10-19). `python3 tools/site/build.py`
writes the 102 pages of `hazri.me/gurpurab` into
`functions/src/vichar-entries.json` as well as into `public/`, and the `api`
Function bundles that file, so the app and the website read the same text from
the same source (`tools/site/articles/*.json`, topics in
`tools/site/categories.json`, see `docs/site-stories.md`) and serving them
costs no Firestore read. A change reaches phones after
`firebase deploy --only functions`; the website's after
`firebase deploy --only hosting:public`.

**Firestore**, as before, for anything else, and for a quick correction: an
entry stored under the same id as a story page (its slug) replaces that page
in the app until the next deploy, with no deploy needed.

```
content/vichar/entries/{id}
```

`firestore.rules` already covers this path: any signed-in phone may read it,
no phone may write it. Entries are added in the Firebase console, or by
whatever the website uses in Phase 3.

## The document

| Field | Type | Notes |
|---|---|---|
| `title` | string | Required. An entry with no title is skipped rather than shown blank. |
| `kind` | string | `article`, `gurdwara`, `guru`, `bani` or `day`. Anything else falls back to `article`. |
| `summary` | string | One or two sentences. Shown under the title in the list and at the top of the entry. |
| `body` | string | The entry itself. Blank lines separate paragraphs; a paragraph that starts `## ` is a heading. |
| `minutes` | number | Reading time **as the source states it**. Not computed: a word count is a poor guess in Gurmukhi and worse in mixed script. Omit it and no time is shown. The story pages state it from their English word count at 200 a minute. |
| `place` | string | A city or region, for a Gurdwara. Shown under the title. |
| `facts` | list of `{label, value}`, or a map of string to string | The labelled rows on design 45 — Where, Marks, Open, Langar. The source decides what appears and in what order (a map's order is not kept by Firestore; a list's is). |
| `tags` | list of string | The chips it is listed under: any of `day`, `gurdwara`, `guru`, `bani`. Omit it and the entry is listed under its `kind`. Every entry is listed under Sikh days regardless. |
| `dates` | list of string | The calendar days it tells the story of, `YYYY-MM-DD`. Used to put the coming days first. |
| `layout` | string | `calendar`, `photo` or `timeline` (see Layouts below). Anything else, or none, is the plain reader of designs 44 and 45. |
| `label` | string | The kind of day in words, e.g. `Prakash Purab`: the eyebrow over the title and the first chip. |
| `image` | string | A Wikimedia Commons photo, `https://commons.wikimedia.org/…` or `upload.wikimedia.org` only. Served, **not loaded by the app**: PRD §8 lists no photo host. |
| `imageCaption` | string | What the photo shows. The photo-led layout writes it over the picture it draws, so the place is named even though its photo is not shown. |
| `quiz` | list of `{question, options, answer, why}` | The story's questions (see Questions): four options, `answer` the index of the right one (0-3), `why` the line shown after. A question that is not whole is left out. Optional. |
| `quizTopic` | string | The Gurmat Quiz topic id the question's Play the quiz opens, e.g. `guru-arjan-dev-ji`. Optional. |

Example:

```json
{
  "title": "Gurdwara Bangla Sahib, Delhi",
  "kind": "gurdwara",
  "place": "New Delhi, India",
  "minutes": 4,
  "summary": "…",
  "facts": {
    "Where": "Baba Kharak Singh Marg, New Delhi",
    "Marks": "The stay of Guru Har Krishan Sahib Ji",
    "Open": "All day, every day",
    "Langar": "Served continuously"
  },
  "body": "First paragraph.\n\nSecond paragraph."
}
```

## Layouts (owner, 2026-10-19)

Chosen from four drawn options: **A for Gurpurabs, B for gurdwaras, C for
multi-day history.** The website's build picks one for every story page
(`layout_of` in `tools/site/articles.py`), and an article's own `"layout"` in
its JSON wins:

| Layout | For | What it shows | Design |
|---|---|---|---|
| `calendar` (A) | Every Gurpurab: Prakash, Gurgaddi, Joti Jot (30 pages) | Since 2026-12-02, option B3: the story's picture as the card's top with the date as a saffron tile on its lower edge, then the countdown ("In 8 days"), title and opening in the navy card; headings with a kesri bar; the facts; the story's question; the next two days in the calendar; Share | 107, `design/review/vichar-article-b-options.png` |
| `photo` (B) | A story listed under Gurdwaras that has a photo on the website (19) | The story's picture (since 2026-12-02; the drawn Gurdwara at dusk only if it cannot load) with the place's name over it, kind and topics as chips, the story, the story's question, previous and next in the calendar | 108 |
| `timeline` (C) | Everything else: Shaheedi, the days of the Panth, Sangrand, Masya, Puranmashi (53) | A navy band with the story's picture (since 2026-12-02) and every date the story is in the calendar (the next in kesri), the opening, then each `## ` section as a step on a line, the first in kesri, then the story's question | 109 |

The same text appears in every layout; only the frame differs. The picture
in every layout is the story's own, bundled in `assets/vichar/stories/`
(`vicharPictureAssetFor`, the same picture as its card in the library); the
app loads no photo, because it reaches nothing PRD §8 does not list.

## Questions (owner, 2026-12-02)

Every article in the app ends with **the story's three questions**, the same
ones the website asks (`tools/site/quiz/*.json`, written from the story's own
text), as the website asks them (the owner first chose one, then "keep 3
question in the app also" the same day): one at a time, with three dots and
"Question 1 of 3". A tap marks the right answer green and a wrong pick red,
says "Right." or "Not quite." with the line of why, then **Next question**
(**See your score** after the third). The end says "You got 2 of 3 right"
with the dots in green and red, **Play the quiz**, which opens the Gurmat
Quiz on the story's topic (`quizTopic`, `quiz_topic` in
`tools/site/articles.py`), and **Try again**. Each is answered once a round,
on the phone: nothing is sent or counted, and it earns no points.

**Share** sends the story's title, summary and **`https://hazri.me/l`**,
Play's listing through a Hosting redirect (owner, 2026-12-15,
`16-sharing.md` VC15, `libraryShareText`; it was the story's page,
`https://hazri.me/gurpurab/<slug>`).

**No article scrolls under Android's navigation bar** (2026-12-02). The
photo-led and timeline articles once did, so on a phone with three buttons
Next question could sit on the Back key, and a tap on Next left the article
for the library. The picture and the navy band still go under the status bar;
the bottom stops above the buttons in all three layouts
(`test/widget/story_question_route_test.dart`, watched failing on the old
layouts).

The questions reach the app inside the story entries (`quiz`, `quizTopic` in
`functions/src/vichar-entries.json`, written by `python3 tools/site/build.py`),
so a change to them needs `firebase deploy --only functions`; an entry without
them shows no question. `test/widget/story_question_test.dart` and
`functions/test/unit/vichar-quiz.test.ts` hold this.

## On the phone (owner, 2026-10-19)

The library is fetched in one call, `GET /api/v1/vichar/entries`, the first
time it is opened in a session — never at app start — and held in memory for
the rest of the session. Each answer is also saved on the phone, as
`vichar-entries.json` in the app's support directory
(`lib/features/library/data/library_store.dart`):

- **With a saved copy**, the library opens on it at once, with or without a
  connection, and fetches a fresh one behind it. When the fresh one differs,
  it replaces the saved copy and the screen shows it; when the fetch fails,
  the saved copy stays.
- **With none** (the first visit after installing), the screen waits for the
  fetch, and with no connection says the library is empty and why.

The saved copy is published text, not the person's own, so it is not in
`user.db` and not in the backup; a restored phone fetches it again. A new or
corrected entry reaches a phone the next time the library is opened in a new
session with a connection, after the server's own 10-minute cache.

## Searching

Search is done on the phone, over the entries already fetched: title, summary
and place, case-folded, substring. There is no ranking, because there are not
enough entries for ranking to beat "it is in there somewhere". The list is
fetched once per session and held, so typing in the search box costs nothing.

## Translation

An entry is stored in one language today. Entries in `pa`, `hi` and `en`
would be three documents, or one document with per-language fields; the app
does not choose for the website, and this is the open question to settle when
the website is built.
