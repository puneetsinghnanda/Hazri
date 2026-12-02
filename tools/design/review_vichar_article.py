"""Draws the options for a Vichar article in the app with its story's picture
and one question at the end (owner, 2026-12-02), for the owner to choose
from. Built from build_phase2's parts with the real story, picture and
questions of Sri Guru Arjan Dev Ji's Prakash Purab.

    python3 tools/design/review_vichar_article.py

Writes design/review/vichar-article/; not on the canvas until one is chosen.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import build_phase2 as d  # noqa: E402

OUT = os.path.join(d.ROOT, "design", "review", "vichar-article")
icon = d.icon
PIC = d._vichar_img("stories/guru-arjun-dev-ji.jpg")
Q = json.load(open(os.path.join(d.ROOT, "tools", "site", "quiz", "01-prakash.json"), encoding="utf-8"))[
    "prakash-purab-guru-arjan-dev-ji"][1]

TITLE = "Prakash Purab of Sri Guru Arjan Dev Ji"
DEK = "The fifth Guru, who built Sri Harmandir Sahib and compiled the Adi Granth."
P1 = ("The Prakash Purab of Sri Guru Arjan Dev Ji celebrates the birth in 1563 of the fifth Sikh Guru at "
      "Goindwal Sahib. He was the youngest son of Sri Guru Ram Das Ji and Bibi Bhani Ji.")
H2 = "What Sri Guru Arjan Dev Ji built"
P2 = ("Guru Arjan Dev Ji became Guru at eighteen. He completed the sarovar at Amritsar and built Sri "
      "Harmandir Sahib in its centre, setting it lower than the land around it and giving it a door on "
      "every side, as a sign that it was open to everyone.")


def topbar() -> str:
    return (f'<div class="row" style="justify-content:space-between;padding:14px 18px 6px">'
            f'<div style="color:var(--ink)">{icon("back", 22)}</div>'
            f'<div style="font-size:14.5px;font-weight:700;color:var(--ink2)">Vichar</div>'
            f'<div style="color:var(--ink)">{icon("share", 20)}</div></div>')


def date_tile() -> str:
    return ('<div class="col" style="width:62px;height:66px;border-radius:16px;background:rgba(255,255,255,.12);'
            'align-items:center;justify-content:center;flex:none">'
            '<div class="disp" style="font-size:26px;font-weight:700;color:#fff;line-height:1">8</div>'
            '<div style="font-size:11px;font-weight:700;color:#F2A24E;letter-spacing:.08em">MAY</div></div>')


def navy(picture_top: bool = False, side_pic: bool = False) -> str:
    pic = (f'<div style="height:170px;margin:-18px -18px 14px;background:url({PIC}) center 30%/cover;'
           f'border-radius:24px 24px 0 0;position:relative">'
           f'<div style="position:absolute;inset:0;background:linear-gradient(180deg,rgba(16,20,58,0) 40%,#262C63)"></div></div>'
           if picture_top else "")
    return f"""
  <div style="background:var(--primary);border-radius:24px;padding:18px;color:#fff;margin:0 16px">
    {pic}
    <div class="row" style="gap:12px">{date_tile()}
      <div class="col"><div style="font-size:11.5px;font-weight:700;color:#F2A24E;letter-spacing:.08em">PRAKASH PURAB</div>
      <div style="font-size:13px;opacity:.85">Friday, 8 May 2026</div></div></div>
    <div class="disp" style="font-size:22px;font-weight:700;line-height:1.2;margin-top:12px">{TITLE}</div>
    <div style="font-size:13.5px;opacity:.85;margin-top:6px;line-height:1.45">{DEK}</div>
    <div class="chip" style="background:rgba(255,255,255,.12);color:#fff;margin-top:12px">3 min read</div>
  </div>"""


def para(t: str) -> str:
    return f'<div style="font-size:15px;line-height:1.7;color:var(--ink2)">{t}</div>'


def h2(t: str) -> str:
    return (f'<div class="row" style="gap:10px;margin-top:4px"><div style="width:22px;height:3px;border-radius:2px;'
            f'background:var(--kesri)"></div><div class="disp" style="font-size:18px;font-weight:700">{t}</div></div>')


def option_a() -> str:
    """A. The picture full width under the calendar card."""
    return f"""{topbar()}
<div class="col" style="gap:14px">
  {navy()}
  <div style="margin:0 16px;height:220px;border-radius:20px;background:url({PIC}) center 30%/cover;box-shadow:var(--shadow)"></div>
  <div class="col" style="gap:12px;padding:0 20px">{para(P1)}{h2(H2)}{para(P2)}</div>
</div>"""


def option_b() -> str:
    """B. The picture built into the top of the calendar card."""
    return f"""{topbar()}
<div class="col" style="gap:16px">
  {navy(picture_top=True)}
  <div class="col" style="gap:12px;padding:0 20px">{para(P1)}{h2(H2)}{para(P2)}</div>
</div>"""


def option_c() -> str:
    """C. The picture beside the opening paragraph, a third of the width, as
    on the website."""
    return f"""{topbar()}
<div class="col" style="gap:16px">
  {navy()}
  <div class="col" style="gap:12px;padding:0 20px">
    <div class="row" style="gap:12px;align-items:flex-start">
      <div style="flex:1">{para(P1)}</div>
      <div style="width:118px;height:148px;border-radius:16px;flex:none;background:url({PIC}) center 30%/cover;box-shadow:var(--shadow)"></div>
    </div>
    {h2(H2)}{para(P2)}
  </div>
</div>"""


def _body() -> str:
    return f'<div class="col" style="gap:12px;padding:0 20px">{para(P1)}{h2(H2)}{para(P2)}</div>'


def kesri_pill(t: str) -> str:
    return (f'<div style="background:var(--kesri);color:#fff;border-radius:999px;padding:4px 11px;font-size:11.5px;'
            f'font-weight:700;letter-spacing:.06em">{t}</div>')


def option_b2() -> str:
    """B2. Edge to edge: the picture under the status bar, the title on it."""
    return f"""
<div style="height:360px;position:relative;background:url({PIC}) center 30%/cover">
  <div style="position:absolute;inset:0;background:linear-gradient(180deg,rgba(12,15,36,.45) 0%,rgba(12,15,36,0) 22%,rgba(12,15,36,0) 45%,rgba(16,20,58,.96) 100%)"></div>
  <div class="row" style="position:absolute;left:0;right:0;top:0;justify-content:space-between;padding:14px 18px;color:#fff">{icon("back", 22)}<div style="font-size:14.5px;font-weight:700">Vichar</div>{icon("share", 20)}</div>
  <div class="col" style="position:absolute;left:20px;right:20px;bottom:18px;color:#fff;gap:6px">
    <div class="row" style="gap:8px">{kesri_pill("PRAKASH PURAB")}<div style="font-size:12.5px;opacity:.9">Friday, 8 May 2026 · 3 min read</div></div>
    <div class="disp" style="font-size:24px;font-weight:700;line-height:1.18">{TITLE}</div>
  </div>
</div>
<div class="col" style="gap:12px;padding:16px 20px 0">
  <div style="font-size:15px;line-height:1.5;color:var(--ink);font-weight:600">{DEK}</div>
  {para(P1)}{h2(H2)}{para(P2)}
</div>"""


def option_b3() -> str:
    """B3. The date tile sits on the picture's lower edge, half on each."""
    return f"""{topbar()}
<div class="col" style="gap:16px">
  <div style="background:var(--primary);border-radius:24px;color:#fff;margin:0 16px;overflow:hidden">
    <div style="height:190px;background:url({PIC}) center 30%/cover"></div>
    <div style="padding:0 18px 18px;position:relative">
      <div class="row" style="gap:12px;margin-top:-34px;align-items:flex-end;padding-top:0"><div style="display:none"></div>
        <div class="col" style="width:66px;height:70px;border-radius:18px;background:var(--kesri);align-items:center;justify-content:center;flex:none;box-shadow:0 6px 16px rgba(0,0,0,.3)">
          <div class="disp" style="font-size:28px;font-weight:700;line-height:1">8</div><div style="font-size:11px;font-weight:700;letter-spacing:.08em">MAY</div></div>
        <div class="col" style="padding-bottom:2px;padding-top:40px"><div style="font-size:11.5px;font-weight:700;color:#F2A24E;letter-spacing:.08em">PRAKASH PURAB</div>
        <div style="font-size:13px;opacity:.85">Friday, 8 May 2026</div></div>
      </div>
      <div class="disp" style="font-size:22px;font-weight:700;line-height:1.2;margin-top:12px">{TITLE}</div>
      <div style="font-size:13.5px;opacity:.85;margin-top:6px;line-height:1.45">{DEK}</div>
    </div>
  </div>
  {_body()}
</div>"""


def option_b4() -> str:
    """B4. The picture fills the whole card; the words sit on it."""
    return f"""{topbar()}
<div class="col" style="gap:16px">
  <div style="margin:0 16px;height:400px;border-radius:24px;position:relative;overflow:hidden;background:url({PIC}) center 25%/cover;color:#fff">
    <div style="position:absolute;inset:0;background:linear-gradient(180deg,rgba(12,15,36,.15) 0%,rgba(12,15,36,0) 30%,rgba(16,20,58,.92) 72%)"></div>
    <div style="position:absolute;left:16px;top:16px">{kesri_pill("8 MAY · PRAKASH PURAB")}</div>
    <div class="col" style="position:absolute;left:18px;right:18px;bottom:18px;gap:6px">
      <div class="disp" style="font-size:23px;font-weight:700;line-height:1.18">{TITLE}</div>
      <div style="font-size:13.5px;opacity:.88;line-height:1.45">{DEK}</div>
      <div style="font-size:12.5px;opacity:.75">Friday, 8 May 2026 · 3 min read</div>
    </div>
  </div>
  {_body()}
</div>"""


def option_b5() -> str:
    """B5. A square picture on the left of the card's top, the date beside it."""
    return f"""{topbar()}
<div class="col" style="gap:16px">
  <div style="background:var(--primary);border-radius:24px;padding:16px;color:#fff;margin:0 16px">
    <div class="row" style="gap:14px;align-items:stretch">
      <div style="width:128px;height:128px;border-radius:18px;flex:none;background:url({PIC}) center 30%/cover"></div>
      <div class="col" style="justify-content:center;gap:4px">
        <div style="font-size:11.5px;font-weight:700;color:#F2A24E;letter-spacing:.08em">PRAKASH PURAB</div>
        <div class="disp" style="font-size:30px;font-weight:700;line-height:1">8 May</div>
        <div style="font-size:13px;opacity:.85">Friday · 2026</div>
        <div class="chip" style="background:rgba(255,255,255,.12);color:#fff;align-self:flex-start;margin-top:6px">3 min read</div>
      </div>
    </div>
    <div class="disp" style="font-size:22px;font-weight:700;line-height:1.2;margin-top:14px">{TITLE}</div>
    <div style="font-size:13.5px;opacity:.85;margin-top:6px;line-height:1.45">{DEK}</div>
  </div>
  {_body()}
</div>"""


def question(answered: bool) -> str:
    q, opts, right, why = Q
    rows = []
    for i, o in enumerate(opts):
        letter = "ABCD"[i]
        if answered and i == right:
            style, mark, mstyle = ("background:#DCEFE5;box-shadow:inset 0 0 0 1.5px #2E7A57;color:#1B1D3A",
                                   "✓", "background:#2E7A57;color:#fff")
        elif answered and i == 0:
            style, mark, mstyle = ("background:#FBE3E1;box-shadow:inset 0 0 0 1.5px #C2463D;color:#1B1D3A",
                                   "✕", "background:#C2463D;color:#fff")
        else:
            style = "background:var(--card);box-shadow:inset 0 0 0 1px var(--rule)" + (
                ";color:var(--muted)" if answered else "")
            mark, mstyle = letter, "background:var(--card2);color:var(--ink2)"
        rows.append(
            f'<div class="row" style="gap:10px;padding:10px 12px;border-radius:14px;{style}">'
            f'<div style="width:26px;height:26px;border-radius:13px;flex:none;display:flex;align-items:center;'
            f'justify-content:center;font-size:12px;font-weight:700;{mstyle}">{mark}</div>'
            f'<div style="font-size:14.5px;font-weight:500;line-height:1.3">{o}</div></div>')
    after = (f'<div style="margin-top:2px;padding:10px 12px;border-radius:12px;background:var(--card2);font-size:13.5px;'
             f'line-height:1.5;color:var(--ink2)"><b style="color:var(--ink)">Not quite.</b> {why}</div>'
             f'<div class="row" style="justify-content:space-between;margin-top:4px">'
             f'<div style="font-size:12.5px;color:var(--muted);line-height:1.35;flex:1">More on Guru Arjan Dev Ji<br>in the Gurmat Quiz</div>'
             f'<div class="chip" style="background:var(--kesri);color:#fff;padding:9px 14px">Play the quiz</div></div>'
             if answered else
             '<div style="font-size:12.5px;color:var(--muted)">Tap an answer. It is in the story above.</div>')
    return f"""
  <div class="card col" style="margin:0 16px;padding:16px;gap:9px">
    <div style="font-size:11.5px;font-weight:700;color:var(--kesriInk);letter-spacing:.1em">TEST YOURSELF</div>
    <div class="disp" style="font-size:17px;font-weight:700;line-height:1.3">{q}</div>
    {"".join(rows)}
    {after}
  </div>"""


def end(answered: bool) -> str:
    return f"""{topbar()}
<div class="col" style="gap:14px">
  <div class="col" style="gap:12px;padding:0 20px">{para(P2)}
  {para("His own bani, more than two thousand shabads, is the largest contribution to Sri Guru Granth Sahib Ji and includes Sukhmani Sahib.")}</div>
  {question(answered)}
  <div class="col" style="padding:0 20px;gap:4px">
    <div class="eyebrow">Next in the calendar</div>
    {d.listrow("calendar", "Shaheedi Purab of Sri Guru Arjan Dev Ji", "Shaheedi · 16 Jun")}
  </div>
</div>"""


OPTIONS = {
    "A": ("A · Picture under the card", option_a()),
    "B": ("B · Picture in the card", option_b()),
    "C": ("C · Picture beside the text", option_c()),
    "B2": ("B2 · Edge to edge", option_b2()),
    "B3": ("B3 · Date on the picture's edge", option_b3()),
    "B4": ("B4 · Picture fills the card", option_b4()),
    "B5": ("B5 · Square picture beside the date", option_b5()),
    "end": ("The end: one question", end(False)),
    "end-answered": ("After an answer", end(True)),
}


def main() -> int:
    os.makedirs(OUT, exist_ok=True)
    for key, (title, body) in OPTIONS.items():
        head = d.HEAD.format(title=title, light=d.css_vars("light"), dark=d.css_vars("dark"), cls="light")
        with open(os.path.join(OUT, f"{key}.html"), "w", encoding="utf-8") as fh:
            fh.write(head + body + d.TAIL)
        print(f"wrote design/review/vichar-article/{key}.html")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
