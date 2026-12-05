"""Draws the options for the tile on Today that replaces the Sikh calendar
card with the day's event and its Vichar story (owner, 2026-11-30), for the
owner to choose from.

Each option is Today scrolled to the tile (design 113's order), built from
build_phase2's parts with the stories' own pictures, light only. Written to
design/review/today-event/; not on the canvas until one is chosen.

    python3 tools/design/review_today_event.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import build_phase2 as d  # noqa: E402

OUT = os.path.join(d.ROOT, "design", "review", "today-event")
icon = d.icon

# 30 November 2026 (15 Maghar 558): the calendar's events, today and next,
# with the picture each story has (tools/vichar/story_pictures.json).
EVENTS = [
    ("Today", "Birth anniversary", "Sahibzada Baba Zorawar Singh Ji", "15 Maghar 558 · 30 Nov",
     "The third son of Sri Guru Gobind Singh Ji, who with his younger brother stood firm at Sirhind.",
     "four-sahibzaade", 3),
    ("Friday", "Shaheedi", "Baba Gurbakhsh Singh Ji", "19 Maghar · 4 Dec",
     "Thirty Singhs who stood against Abdali at Sri Harmandir Sahib.", "sri-harmandar-sahib", 3),
    ("12 Dec", "Gurgaddi Purab", "Sri Guru Gobind Singh Ji", "27 Maghar · 12 Dec",
     "The nine-year-old tenth Guru.", "guru-gobind-singh-ji", 4),
    ("14 Dec", "Gurgaddi", "Guru Khalsa at Chamkaur Sahib", "29 Maghar · 14 Dec",
     "When the Panj Pyare gave the Guru an order.", "panj-pyare", 3),
]


def pic(name: str) -> str:
    return d._vichar_img(f"stories/{name}.jpg")


def pill(text: str, solid: bool = False) -> str:
    style = ("background:var(--kesri);color:#fff" if solid else
             "background:rgba(12,15,36,.55);color:#fff;backdrop-filter:blur(4px)")
    return (f'<div style="{style};border-radius:999px;padding:3px 10px;font-size:11.5px;font-weight:700;'
            f'white-space:nowrap">{text}</div>')


def option_a() -> str:
    """A. The story card: the picture on the left, the day and the story's
    first line, Read the story; the calendar a small link."""
    when, kind, name, date, line, img, mins = EVENTS[0]
    return f"""
  <div class="card" style="padding:12px;overflow:hidden">
    <div class="row" style="gap:12px;align-items:stretch">
      <div style="width:104px;height:128px;border-radius:14px;flex:none;background:url({pic(img)}) center/cover"></div>
      <div class="col" style="flex:1;min-width:0;gap:3px">
        <div class="row" style="gap:6px">{pill(when, True)}<span style="font-size:12px;font-weight:700;color:var(--kesriInk)">{kind}</span></div>
        <div class="disp" style="font-size:16.5px;font-weight:700;line-height:1.2;margin-top:2px">{name}</div>
        <div style="font-size:12.5px;color:var(--ink2);line-height:1.35">{line}</div>
        <div style="flex:1"></div>
        <div class="row" style="gap:6px;font-size:12px;color:var(--muted)">{icon("nitnem", 13)}{mins} min · {date}</div>
      </div>
    </div>
    <div class="row" style="justify-content:space-between;margin-top:10px;padding-top:10px;border-top:1px solid var(--rule)">
      <div style="font-size:13.5px;font-weight:700;color:var(--kesriInk)">Read the story</div>
      <div class="row" style="gap:4px;font-size:12.5px;font-weight:600;color:var(--muted)">{icon("calendar", 14)}Sikh calendar</div>
    </div>
  </div>"""


def option_b() -> str:
    """B. The picture first: the event over its picture, full width, with
    Read the story; the next event a line underneath."""
    when, kind, name, date, line, img, mins = EVENTS[0]
    nxt = EVENTS[1]
    return f"""
  <div class="card" style="padding:0;overflow:hidden">
    <div style="height:190px;position:relative;background:url({pic(img)}) center 30%/cover">
      <div style="position:absolute;inset:0;background:linear-gradient(180deg,rgba(12,15,36,0) 30%,rgba(12,15,36,.88))"></div>
      <div style="position:absolute;left:12px;top:12px">{pill(when + " · " + kind, True)}</div>
      <div class="col" style="position:absolute;left:14px;right:14px;bottom:12px;color:#fff;gap:2px">
        <div class="disp" style="font-size:19px;font-weight:700;line-height:1.2">{name}</div>
        <div style="font-size:12.5px;opacity:.85">{date}</div>
      </div>
    </div>
    <div class="row" style="gap:10px;padding:12px 14px">
      <div class="btn" style="flex:1;min-height:42px;font-size:14px;border-radius:12px;background:var(--primary);color:var(--onPrimary)">{icon("nitnem", 16)}Read the story · {mins} min</div>
      <div class="btn" style="min-height:42px;padding:0 14px;border-radius:12px;background:var(--card2);color:var(--ink2)">{icon("calendar", 18)}</div>
    </div>
    <div class="row" style="gap:8px;padding:10px 14px;border-top:1px solid var(--rule);font-size:12.5px;color:var(--muted)">
      <span style="font-weight:700;color:var(--ink2)">Next</span> {nxt[2]} · {nxt[0]}
    </div>
  </div>"""


def option_c() -> str:
    """C. Today and the days ahead: today's event large with its picture,
    then the next two with small pictures, each opening its story."""
    when, kind, name, date, line, img, mins = EVENTS[0]
    rows = "".join(
        f'<div class="row" style="gap:10px;padding:9px 0;border-top:1px solid var(--rule)">'
        f'<div style="width:44px;height:44px;border-radius:12px;flex:none;background:url({pic(e[5])}) center/cover"></div>'
        f'<div class="col" style="flex:1;min-width:0"><div style="font-size:14px;font-weight:700;line-height:1.25">{e[2]}</div>'
        f'<div style="font-size:12px;color:var(--muted)">{e[1]} · {e[3]}</div></div>'
        f'<div style="font-size:12px;font-weight:700;color:var(--kesriInk)">{e[0]}</div></div>'
        for e in EVENTS[1:3])
    return f"""
  <div class="card col" style="padding:14px 14px 6px">
    <div class="row" style="justify-content:space-between;margin-bottom:10px">
      <div class="disp" style="font-size:18px;font-weight:700">Sikh calendar</div>
      <div style="font-size:13px;font-weight:700;color:var(--kesriInk)">See all</div>
    </div>
    <div style="height:150px;border-radius:14px;position:relative;overflow:hidden;background:url({pic(img)}) center 30%/cover">
      <div style="position:absolute;inset:0;background:linear-gradient(180deg,rgba(12,15,36,0) 35%,rgba(12,15,36,.85))"></div>
      <div style="position:absolute;left:10px;top:10px">{pill(when, True)}</div>
      <div class="col" style="position:absolute;left:12px;right:12px;bottom:10px;color:#fff">
        <div style="font-size:11.5px;font-weight:700;opacity:.85;letter-spacing:.04em">{kind.upper()}</div>
        <div class="disp" style="font-size:17px;font-weight:700;line-height:1.2">{name}</div>
      </div>
    </div>
    <div style="height:6px"></div>
    {rows}
  </div>"""


def option_d() -> str:
    """D. A row of days: today and the next three as tall picture cards that
    scroll sideways, each opening its story; See all opens the calendar."""
    cards = "".join(
        f'<div class="col" style="flex:none;width:{168 if i == 0 else 138}px;border-radius:16px;overflow:hidden;'
        f'background:var(--card);box-shadow:var(--shadow)">'
        f'<div style="height:{150 if i == 0 else 124}px;position:relative;background:url({pic(e[5])}) center 30%/cover">'
        f'<div style="position:absolute;left:8px;top:8px">{pill(e[0], i == 0)}</div></div>'
        f'<div class="col" style="padding:9px 10px 11px;gap:2px">'
        f'<div style="font-size:11px;font-weight:700;color:var(--kesriInk)">{e[1]}</div>'
        f'<div style="font-size:13.5px;font-weight:700;line-height:1.25">{e[2]}</div>'
        f'<div style="font-size:11.5px;color:var(--muted)">{e[3]}</div></div></div>'
        for i, e in enumerate(EVENTS))
    return f"""
  <div class="col" style="gap:10px">
    <div class="row" style="justify-content:space-between">
      <div class="disp" style="font-size:18px;font-weight:700">Sikh calendar</div>
      <div style="font-size:13px;font-weight:700;color:var(--kesriInk)">See all</div>
    </div>
    <div class="row" style="gap:10px;overflow:hidden;align-items:flex-start;margin-right:-20px">{cards}</div>
  </div>"""


def today(tile: str) -> str:
    return f"""
<div class="col" style="gap:12px;padding:16px 20px 0">
  <div class="btn" style="background:var(--primary);color:var(--onPrimary)">
    {icon("nitnem", 20)}<div>Start your Nitnem</div></div>
  {tile}
  {d.quiz_card()}
</div>
{d.nav("today")}
"""


OPTIONS = {
    "A": ("A · The story card", option_a()),
    "B": ("B · The picture first", option_b()),
    "C": ("C · Today and the days ahead", option_c()),
    "D": ("D · A row of days", option_d()),
    "now": ("Now · the Sikh calendar card", d.today_calendar_card()),
}


def main() -> int:
    os.makedirs(OUT, exist_ok=True)
    for key, (title, tile) in OPTIONS.items():
        head = d.HEAD.format(title=title, light=d.css_vars("light"), dark=d.css_vars("dark"), cls="light")
        with open(os.path.join(OUT, f"{key}.html"), "w", encoding="utf-8") as fh:
            fh.write(head + today(tile) + d.TAIL)
        print(f"wrote design/review/today-event/{key}.html")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
