# Google Play listing images

`play/` is what goes into Play Console -> Grow -> Store presence -> Main store
listing, in style B, "Bold" (chosen by the owner on 2026-11-01 from three):
white, an all-caps headline with one word ringed, a dashed path to the
sun-arc mark, chips round the phone, and the slide's card lifted out of the
screen.

| File | Size | Play Console field |
|---|---|---|
| `icon-512.png` | 512 x 512 | App icon (the launcher mark from `make_icons.py`) |
| `feature-graphic.png` | 1024 x 500 | Feature graphic |
| `feature-graphic-a.png` | 1024 x 500 | Feature graphic, light (2026-11-29): Paath with the sangat; Discover, Simran, a quiz question and the Saakhis |
| `feature-graphic-b.png` | 1024 x 500 | Feature graphic, night (2026-11-29): Listen live. Learn every day.; the same four screens. Redraw both alone with `node tools/store/build.js features` |
| `screenshot-1.png` ... `screenshot-8.png` | 1080 x 1920 | Phone screenshots, in this order |
| `developer/icon-monogram.png` | 512 x 512 | Developer page icon: PSN, for every app Puneet Singh Nanda publishes |
| `developer/icon-mark.png` | 512 x 512 | Developer page icon, the alternative: Hazri's mark |
| `developer/header.jpg` | 4096 x 2304 | Developer page header image (under 1 MB, as Play asks) |

They are **drawn, not edited**: change `tools/store/slides.json` (headlines,
the ringed word, which screen each slide shows, the card lifted out of it) or
`tools/store/build.js` (the layout), then run

```bash
node tools/store/build.js
```

Each screenshot is a **current** screen from `design/html/` (see
`design/canvas.html`). Play wants screenshots to show the app as it is, so
when a screen used here is superseded, or the build stops matching it, change
the slide with it. The headlines are English only, and no caption quotes
Gurbani (CLAUDE.md rule 3).
